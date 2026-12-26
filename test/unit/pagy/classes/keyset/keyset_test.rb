# frozen_string_literal: true

require 'unit/test_helper'
require 'pagy/modules/b64'

describe "Pagy Keyset" do
  [Pet, PetSequel].each do |model|
    describe "Pagy Keyset with #{model}" do
      describe 'initialize' do
        it 'raises TypeError on wrong set type' do
          _ { Pagy::Keyset.new(10) }.must_raise TypeError
        end

        it 'raises ArgumentError without arguments' do
          # Pagy::Keyset.new(set, **) -> initialize(set, **)
          # Calling without arguments on the class itself via factory might be tricky to catch directly
          # as ArgumentError unless we define a method that expects args.
          # The factory self.new(set, **) raises ArgumentError if set is missing.
          _ { Pagy::Keyset.new }.must_raise ArgumentError
        end

        it 'raises InternalError without order' do
          # .new creates the subclass, which calls initialize -> extract_keyset -> validation
          # Use select(:id) to ensure it's a relation but strip order (if any default)
          unordered_set = model == Pet ? model.select(:id) : model.dataset.select(:id).unordered

          # We need to catch the specific InternalError from keyset.rb:38
          # raise InternalError, 'the set must be ordered' if @keyset.empty?
          err = _ { Pagy::Keyset.new(unordered_set) }.must_raise Pagy::InternalError
          _(err.message).must_match(/the set must be ordered/)
        end

        it 'is an instance of Pagy::Keyset' do
          # returns a subclass instance, which is_a? Pagy::Keyset
          _(Pagy::Keyset.new(model.order(:id))).must_be_kind_of Pagy::Keyset
        end

        it 'treats malformed base64 page param as first page' do
          # Garbage that fails Base64.urlsafe_decode64 (raises ArgumentError)
          pagy = Pagy::Keyset.new(model.order(:id), page: 'NOT_BASE64', limit: 5)
          _(pagy.page).must_be_nil
          _(pagy.records.size).must_equal 5
        end

        it 'treats malformed JSON page param as first page' do
          # Valid base64 of "hello" but not valid JSON (raises JSON::ParserError)
          pagy = Pagy::Keyset.new(model.order(:id), page: 'aGVsbG8', limit: 5)
          _(pagy.page).must_be_nil
          _(pagy.records.size).must_equal 5
        end

        it 'treats a page param longer than MAX_PAGE_LENGTH as first page' do
          page = Pagy::B64.urlsafe_encode("[5]#{' ' * Pagy::Keyset::MAX_PAGE_LENGTH}") # a valid cutoff padded with JSON spaces
          pagy = Pagy::Keyset.new(model.order(:id), page:, limit: 5)
          _(pagy.page).must_be_nil
          _(pagy.records.map(&:id)).must_equal [1, 2, 3, 4, 5]
        end

        let(:not_cutoffs) do
          { 'integer'       => 5,
            'string'        => 'x',
            'hash'          => { 'id' => 5 },
            'short array'   => [],
            'long array'    => [5, 6],
            'nested array'  => [[5, 6]],
            'nested hash'   => [{ 'id' => 5 }] }
        end

        it 'treats a page param that is not a cutoff as first page' do
          not_cutoffs.each do |reason, value|
            pagy = Pagy::Keyset.new(model.order(:id), page: Pagy::B64.urlsafe_encode(value.to_json), limit: 5)

            _(pagy.page).must_be_nil reason
            _(pagy.records.map(&:id)).must_equal [1, 2, 3, 4, 5], reason
          end
        end

        let(:non_scalar_date_cutoffs) do
          { 'array value' => [%w[2020-01-01 2020-01-02], 3],
            'hash value'  => [{ 'a' => 1 }, 3] }
        end

        it 'treats a cutoff with non-scalar values as first page' do
          set = model.order(:birthdate, :id)
          first_ids = set.limit(3).map(&:id)
          non_scalar_date_cutoffs.each do |reason, cutoff|
            pagy = Pagy::Keyset.new(set, page: Pagy::B64.urlsafe_encode(cutoff.to_json), limit: 3)

            _(pagy.page).must_be_nil reason
            _(pagy.records.map(&:id)).must_equal first_ids, reason
          end
        end

        if model == Pet
          let(:non_scalar_time_cutoffs) do
            { 'array value' => [[1, 2], 3],
              'hash value'  => [{ 'a' => 1 }, 3] }
          end

          it 'treats a datetime cutoff with non-scalar values as first page' do
            set = Event.order(:time, :id)
            first_ids = set.limit(3).map(&:id)
            non_scalar_time_cutoffs.each do |reason, cutoff|
              pagy = Pagy::Keyset.new(set, page: Pagy::B64.urlsafe_encode(cutoff.to_json), limit: 3)

              _(pagy.page).must_be_nil reason
              _(pagy.records.map(&:id)).must_equal first_ids, reason
            end
          end
        else
          it 'treats a cutoff with uncastable values as first page' do
            { 'invalid integer' => [model.order(:id), ['not_an_int']],
              'boolean integer' => [model.order(:id), [true]],
              'invalid date'    => [model.order(:birthdate, :id), ['not-a-date', 3]] }.each do |reason, (set, cutoff)|
              pagy = Pagy::Keyset.new(set, page: Pagy::B64.urlsafe_encode(cutoff.to_json), limit: 3)

              _(pagy.page).must_be_nil reason
              _(pagy.records.map(&:id)).must_equal set.limit(3).map(&:id), reason
            end
          end
        end
      end

      describe 'uses optional options' do
        it 'use the :tuple_comparison' do
          pagy    = Pagy::Keyset.new(model.order(:animal, :name, :id),
                                     page:             "WyJjYXQiLCJFbGxhIiwxOF0", # ["cat","Ella",18]
                                     limit:            10,
                                     tuple_comparison: true)
          records = pagy.records

          _(records.size).must_equal 10
          _(records.first.id).must_equal 13
        end

        it 'use the :pre_serialize' do
          pagy    = Pagy::Keyset.new(model.order(:animal, :name, :id),
                                     page:          "WyJjYXQiLCJFbGxhIiwxOF0", # ["cat","Ella",18]
                                     limit:         10,
                                     pre_serialize: ->(attr) { attr[:name] = attr[:name].to_s })
          records = pagy.records

          # Next page token should reflect the transformed attribute if pre_serialize works
          # "WyJkb2ciLCJEZW5pcyIsNDRd" -> ["dog", "Denis", 44]
          _(pagy.next).must_equal "WyJkb2ciLCJEZW5pcyIsNDRd"
          _(records.size).must_equal 10
          _(records.first.id).must_equal 13
        end

        describe 'index hint optimization' do
          it 'adds the hint condition for asc order' do
            pagy = Pagy::Keyset.new(model.order(:animal, :id))
            predicate = pagy.send(:compose_predicate)
            q_animal = model == Pet ? '"pets"."animal"' : '`pets_sequel`.`animal`'
            _(predicate).must_include "#{q_animal} >= :animal AND"
          end

          it 'adds the hint condition for desc order' do
            set = model == Pet ? model.order(animal: :desc, id: :desc) : model.order(Sequel.desc(:animal), Sequel.desc(:id))
            pagy = Pagy::Keyset.new(set)
            predicate = pagy.send(:compose_predicate)
            q_animal = model == Pet ? '"pets"."animal"' : '`pets_sequel`.`animal`'
            _(predicate).must_include "#{q_animal} <= :animal AND"
          end

          it 'ignores the hint for single column keyset' do
            pagy = Pagy::Keyset.new(model.order(:id))
            predicate = pagy.send(:compose_predicate)
            q_id = model == Pet ? '"pets"."id"' : '`pets_sequel`.`id`'
            _(predicate).wont_include "#{q_id} >= :id AND"
          end

          it 'works with tuple comparison' do
            pagy = Pagy::Keyset.new(model.order(:animal, :name, :id),
                                    tuple_comparison: true)
            predicate = pagy.send(:compose_predicate)
            q_animal = model == Pet ? '"pets"."animal"' : '`pets_sequel`.`animal`'
            _(predicate).wont_include "#{q_animal} >= :animal AND"
            _(predicate).must_include " > " # tuple operator
          end
        end
      end

      describe 'extract_keyset' do
        it 'extracts the keyset from the set order (single column)' do
          pagy = Pagy::Keyset.new(model.order(:id))

          _(pagy.instance_variable_get(:@keyset)).must_equal({ :id => :asc })

          set  = model == Pet ? model.order(id: :desc) : model.order(Sequel.desc(:id))
          pagy = Pagy::Keyset.new(set)

          _(pagy.instance_variable_get(:@keyset)).must_equal({ :id => :desc })
        end

        it 'extracts the keyset from the set order (multiple columns)' do
          set  = if model == Pet
                   model.order(animal: :desc, id: :asc)
                 else
                   model.order(Sequel.desc(:animal), Sequel.asc(:id))
                 end
          pagy = Pagy::Keyset.new(set)

          _(pagy.instance_variable_get(:@keyset)).must_equal({ animal: :desc, :id => :asc })
        end

        if model == PetSequel
          it 'skips unrestricted primary keys' do
            # Specific Sequel model behavior test
            model.unrestrict_primary_key
            p = Pagy::Keyset.new(model.order(:id),
                                 page:  "WzEwXQ", # [10]
                                 limit: 10)

            _(p.next).must_equal "WzIwXQ" # [20]
            _(model.restrict_primary_key?).must_equal false

            model.restrict_primary_key
            p = Pagy::Keyset.new(model.order(:id),
                                 page:  "WzEwXQ",
                                 limit: 10)

            _(p.next).must_equal "WzIwXQ"
            _(model.restrict_primary_key?).must_equal true
          end
        end
      end

      describe 'handles the page/cut' do
        it 'handles the page/cut for the first page' do
          pagy = Pagy::Keyset.new(model.order(:id), limit: 10)

          _(pagy.page).must_be_nil
          _(pagy.next).must_equal "WzEwXQ" # [10]
        end

        it 'handles the page/cut for the second page' do
          pagy = Pagy::Keyset.new(model.order(:id), limit: 10, page: "WzEwXQ")

          _(pagy.page).must_equal "WzEwXQ"
          _(pagy.records.first.id).must_equal 11
          _(pagy.next).must_equal "WzIwXQ" # [20]
        end

        it 'handles the page/cut for the last page' do
          pagy = Pagy::Keyset.new(model.order(:id), limit: 10, page: "WzQwXQ") # [40]

          _(pagy.page).must_equal "WzQwXQ"
          _(pagy.records.first.id).must_equal 41
          _(pagy.next).must_be_nil
        end
      end

      describe 'other requirements' do
        it 'adds the required columns to the selected values' do
          set  = model.order(:animal, :name, :id).select(:name)
          pagy = Pagy::Keyset.new(set, limit: 10)
          pagy.records
          set = pagy.instance_variable_get(:@set)

          expected = %i[animal id name]
          actual = (model == Pet ? set.select_values.map(&:to_sym) : set.opts[:select]).sort

          _(actual).must_equal expected
        end
      end

      describe 'integrity of results' do
        def slurp_by_page(page: nil, records: [], &block)
          result = yield(page)
          records << result[:records]
          result[:page] ? slurp_by_page(page: result[:page], records: records, &block) : records
        end

        mixed_set = if model == Pet
                      model.order(animal: :asc, birthdate: :desc, id: :asc)
                    elsif model == PetSequel
                      model.order(:animal, Sequel.desc(:birthdate), :id)
                    end

        [model.order(:id),
         model.order(:animal, :name, :id),
         mixed_set].each_with_index do |set, i|
          it "pulls all the records in set#{i} without repetitions" do
            pages = slurp_by_page do |page|
              pagy = Pagy::Keyset.new(set, page: page, limit: 9)
              { records: pagy.records, page: pagy.next }
            end

            collection = set.to_a

            _(collection.size).must_equal 50
            _(pages.flatten).must_equal collection
            _(collection.each_slice(9).to_a).must_equal pages
          end
        end
      end
    end
  end
end

describe "Pagy Keyset with a decimal keyset" do
  [Product, ProductSequel].each do |model|
    describe "with #{model}" do
      let(:set)              { model.order(:price, :id) }
      let(:unbounded_prices) { ['1e1000', '-1e1000', '1e1000000', "1#{'0' * 2000}"] }
      let(:bounded_prices)   { %w[3.50 1e999 1e-1000 Infinity NaN] }

      it 'treats a cutoff decimal beyond MAX_DECIMAL_DIGITS as first page' do
        unbounded_prices.each do |price|
          pagy = Pagy::Keyset.new(set, page: Pagy::B64.urlsafe_encode([price, 3].to_json), limit: 3)

          _(pagy.page).must_be_nil price
          _(pagy.records.map(&:id)).must_equal [1, 2, 3], price
        end
      end

      it 'keeps a cutoff decimal within MAX_DECIMAL_DIGITS' do
        bounded_prices.each do |price|
          page = Pagy::B64.urlsafe_encode([price, 3].to_json)

          _(Pagy::Keyset.new(set, page:, limit: 3).page).must_equal page, price
        end
      end
    end
  end
end
