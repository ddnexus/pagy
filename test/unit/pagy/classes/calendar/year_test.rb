# frozen_string_literal: true

require 'unit/test_helper'
require 'pagy/classes/calendar/calendar'

describe 'Pagy::Calendar::Year Specs' do
  let(:period) { [Time.zone.local(2021, 10, 21, 13, 18, 23, 0), Time.zone.local(2023, 11, 13, 15, 43, 40, 0)] }
  let(:default_opts) { { period: period } }

  before do
    Time.zone = 'Etc/GMT+5'
  end

  after do
    Time.zone = 'UTC'
  end

  def build(opts = {})
    Pagy::Calendar::Year.new(**default_opts, **opts)
  end

  describe 'variables' do
    it 'computes variables for page 1 (default)' do
      p = build
      _(p.instance_variable_get(:@initial)).must_equal Time.zone.local(2021)
      _(p.instance_variable_get(:@final)).must_equal Time.zone.local(2024)
      _(p.from).must_equal Time.zone.local(2021)
      _(p.to).must_equal Time.zone.local(2022)
      _(p.last).must_equal 3
      _(p.page).must_equal 1
    end

    it 'computes variables for page 2' do
      p = build(page: 2)
      _(p.from).must_equal Time.zone.local(2022)
      _(p.to).must_equal Time.zone.local(2023)
    end

    it 'computes variables for last page' do
      p = build(page: 3)
      _(p.from).must_equal Time.zone.local(2023)
      _(p.to).must_equal Time.zone.local(2024)
    end

    it 'computes variables for desc order' do
      p = build(order: :desc, page: 1)
      _(p.from).must_equal Time.zone.local(2023)
      _(p.to).must_equal Time.zone.local(2024)
    end
  end

  describe '#page_at' do
    it 'returns page number for time' do
      p = build
      _(p.send(:page_at, Time.zone.local(2021, 10, 21))).must_equal 1
      _(p.send(:page_at, Time.zone.local(2022, 1, 1))).must_equal 2
      _(p.send(:page_at, Time.zone.local(2023, 11, 13))).must_equal 3
    end

    it 'returns page number for time (desc)' do
      p = build(order: :desc)
      _(p.send(:page_at, Time.zone.local(2021, 10, 21))).must_equal 3
      _(p.send(:page_at, Time.zone.local(2023, 11, 13))).must_equal 1
    end
  end

  # Midnight does not exist on the days that start DST at 00:00: they start at 01:00
  describe 'DST starting at midnight' do
    it 'starts and ends each page at the beginning of the year' do
      Time.zone = 'America/Lima'
      period    = [Time.zone.local(1994, 5, 5), Time.zone.local(1996, 5, 5)]
      p1        = build(period: period)
      p2        = build(period: period, page: 2)
      _(p1.from).must_equal Time.zone.local(1994, 1, 1, 1)
      _(p1.to).must_equal Time.zone.local(1995, 1, 1)
      _(p2.from).must_equal Time.zone.local(1995, 1, 1)
      _(p2.to).must_equal Time.zone.local(1996, 1, 1)
    end
  end
end
