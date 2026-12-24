# frozen_string_literal: true

require 'unit/test_helper'
require 'pagy/classes/calendar/calendar'

describe 'Pagy::Calendar::Day Specs' do
  let(:period) { [Time.zone.local(2021, 10, 21, 13, 18, 23, 0), Time.zone.local(2023, 11, 13, 15, 43, 40, 0)] }
  let(:default_opts) { { period: period } }

  before do
    Time.zone = 'Etc/GMT+5'
  end

  after do
    Time.zone = 'UTC'
  end

  def build(opts = {})
    Pagy::Calendar::Day.new(**default_opts, **opts)
  end

  describe 'variables' do
    it 'computes variables for page 1' do
      p = build
      _(p.instance_variable_get(:@initial)).must_equal Time.zone.local(2021, 10, 21)
      _(p.instance_variable_get(:@final)).must_equal Time.zone.local(2023, 11, 14)
      _(p.from).must_equal Time.zone.local(2021, 10, 21)
      _(p.to).must_equal Time.zone.local(2021, 10, 22)
      _(p.last).must_equal 754
    end

    it 'computes variables for page 2' do
      p = build(page: 2)
      _(p.from).must_equal Time.zone.local(2021, 10, 22)
      _(p.to).must_equal Time.zone.local(2021, 10, 23)
    end

    it 'computes variables for desc order' do
      p = build(order: :desc)
      _(p.from).must_equal Time.zone.local(2023, 11, 13)
      _(p.to).must_equal Time.zone.local(2023, 11, 14)
    end
  end

  describe '#page_at' do
    it 'returns page number' do
      p = build
      _(p.send(:page_at, Time.zone.local(2021, 10, 21))).must_equal 1
      _(p.send(:page_at, Time.zone.local(2021, 10, 26))).must_equal 6
      _(p.send(:page_at, Time.zone.local(2023, 11, 13))).must_equal 754
    end

    it 'returns the page of the same instant in another zone' do
      p    = build
      time = Time.zone.local(2021, 10, 26, 22) # 2021-10-27 03:00 UTC
      _(p.send(:page_at, time.in_time_zone('Etc/UTC'))).must_equal 6
      _(p.send(:page_at, Time.zone.local(2023, 11, 13, 23, 59, 59.5), fit_time: true)).must_equal 754
    end
  end

  # Midnight does not exist on the days that start DST at 00:00: they start at 01:00
  describe 'DST starting at midnight' do
    it 'starts and ends each page at the beginning of the day' do
      Time.zone = 'Africa/Cairo'
      period    = [Time.zone.local(2025, 4, 24, 10), Time.zone.local(2025, 4, 27, 10)]
      p         = build(period: period, page: 2)
      _(p.from).must_equal Time.zone.local(2025, 4, 25, 1)
      _(p.to).must_equal Time.zone.local(2025, 4, 26)
    end

    it 'keeps all the pages of a period that starts that day' do
      Time.zone = 'Africa/Cairo'
      period    = [Time.zone.local(2025, 4, 25, 10), Time.zone.local(2025, 4, 27, 10)]
      p         = build(period: period, page: 3)
      _(p.last).must_equal 3
      _(p.from).must_equal Time.zone.local(2025, 4, 27)
      _(p.to).must_equal Time.zone.local(2025, 4, 28)
      _(p.send(:page_at, Time.zone.local(2025, 4, 26, 0, 30))).must_equal 2
    end
  end
end
