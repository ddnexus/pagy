# frozen_string_literal: true

require_relative '../../modules/abilities/shiftable'
require_relative '../../modules/abilities/rangeable'

class Pagy
  # Implements Offset Pagination
  class Offset < Pagy
    DEFAULT    = { page: 1 }.freeze
    MAX_OFFSET = (2**63) - 1 # largest OFFSET accepted by SQLite, PostgreSQL and MySQL

    autoload :Countless, Pathname.new(__dir__).join('countless')
    autoload :Countish,  Pathname.new(__dir__).join('countish')

    include Rangeable
    include Shiftable
    include NumericHelpers

    def initialize(**)
      assign_options(**)
      assign_and_check(limit: 1, count: 0, page: 1)
      assign_last
      assign_offset

      unless in_range? { @page <= @last }
        assign_empty_page_variables
        return
      end

      @from = @offset + 1
      @from = @count if @from > @count
      @to   = @offset + @limit
      @to   = @count if @to > @count
      @in   = @to - @from + 1
      @in   = @count if @in > @count

      assign_previous_and_next
    end

    attr_reader :offset, :count, :from, :to, :in, :previous, :next, :last
    alias pages last

    def records(collection)
      collection.offset(@offset).limit(@limit)
    end

    protected

    def offset? = true

    def assign_last
      # Integer division: a Float quotient loses precision for counts past 2**53,
      # which can make the actual last page look out of range
      @last = (@count + @limit - 1) / @limit
      @last = 1 if @last < 1
    end

    def assign_offset
      @offset = @limit * (@page - 1)
      @offset = MAX_OFFSET if @offset > MAX_OFFSET
    end

    # Called by false in_range?
    def assign_empty_page_variables
      @in = @from = @to = 0                # options relative to the actual page
      @offset   = [@count, MAX_OFFSET].min # the empty page starts right after the last record
      @previous = @last                    # @previous relative to the actual page
    end

    prepend Deprecated::Offset if defined?(Deprecated::Offset)
  end
end
