# A date known to the year, the month or the day, kept as "2024", "2024-05" or "2024-05-12".
module PartialDate
  FORMAT = /\A(\d{4})(?:-(\d{2})(?:-(\d{2}))?)?\z/
  LOOSE_FORMAT = /\A(\d{4})(?:年|[-\/.年](\d{1,2})(?:月|[-\/.月](\d{1,2})日?)?)?\z/

  class << self
    # Accepts "2024/5", "２０２４年５月" and the like. Leaves what it can't read for validation to reject.
    def normalize(value)
      text = value.to_s.unicode_normalize(:nfkc).gsub(/\s/, "")

      if match = text.match(LOOSE_FORMAT)
        match.captures.compact.map { |part| part.rjust(2, "0") }.join("-")
      else
        text.presence
      end
    end

    def valid?(value)
      if match = value.to_s.match(FORMAT)
        year, month, day = match.captures.map { |part| part&.to_i }
        Date.valid_date?(year, month || 1, day || 1)
      end
    end

    # Compares only as finely as both dates are known, so "2024" equals "2024-05".
    def compare(one, other)
      length = [ one.length, other.length ].min
      one.first(length) <=> other.first(length)
    end

    def cover?(started_on, ended_on, date)
      (started_on.blank? || compare(started_on, date) <= 0) && (ended_on.blank? || compare(ended_on, date) >= 0)
    end

    def year(value)
      value&.first(4)&.to_i
    end
  end
end
