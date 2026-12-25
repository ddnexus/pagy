# frozen_string_literal: true

class Pagy
  SERIES_SLOTS = 7

  protected

  # The array of page numbers and :gap e.g. [1, :gap, 8, "9", 10, :gap, 36]
  def series(slots: @options[:slots] || SERIES_SLOTS, compact: @options[:compact], **)
    raise OptionError.new(self, :slots, 'to be an Integer >= 0', slots) unless slots.is_a?(Integer) && slots >= 0
    return [] if slots.zero?

    series = if slots >= @last
               (1..@last).to_a
             else
               half  = (slots - 1) / 2                       # even slots makes the left half shorter by 1
               start = if @page <= half                      # @page in the first half
                         1
                       elsif @page > (@last - slots + half)  # @page in the last half
                         @last - slots + 1
                       else                                  # @page in the middle
                         @page - half
                       end
               (start...(start + slots)).to_a.tap do |s|
                 unless compact || slots < SERIES_SLOTS      # Set first, last and :gap when needed
                   s[0]  = 1
                   s[1]  = :gap unless s[1]  == 2
                   s[-2] = :gap unless s[-2] == @last - 1
                   s[-1] = @last
                 end
               end
             end
    current = series.index(@page)
    series[current] = @page.to_s if current
    series
  end
end
