# 年表: the creator's works, renames and spells of activity on one timeline.
class Creator::Chronicle
  Entry = Data.define(:date, :type, :subject, :detail)
  Section = Data.define(:year, :entries, :active)
  Gap = Data.define(:started_on, :ended_on)

  attr_reader :creator, :order

  def initialize(creator, order: nil)
    @creator = creator
    @order = order == "oldest" ? "oldest" : "newest"
  end

  def sections
    sorted = (year_sections + gaps).sort_by { |section| position_of(section) }
    order == "oldest" ? sorted : sorted.reverse
  end

  def undated_works
    works.reject(&:released_on)
  end

  def empty?
    entries.none? && undated_works.none?
  end

  private
    def works
      @works ||= creator.works.includes(credits: [ :name, creator: :names ]).to_a
    end

    def entries
      @entries ||= work_entries + period_entries + name_entries
    end

    def work_entries
      works.select(&:released_on).map { |work| Entry.new(work.released_on, :work, work, nil) }
    end

    def period_entries
      periods.each_with_index.flat_map do |period, index|
        previous, following = (periods[index - 1] if index.positive?), periods[index + 1]
        beginning = Entry.new(period.started_on, previous ? :comeback : :debut, period, nil)
        ending = Entry.new(period.ended_on, :ending, period, period.ending || (following ? "hiatus" : "finished")) if period.ended_on

        [ beginning, ending ].compact
      end
    end

    # The first name isn't news. A later one is a rename if it took over from a name that was given up.
    def name_entries
      creator.names.each_cons(2).filter_map do |previous, name|
        Entry.new(name.started_on, previous.ended_on ? :rename : :new_name, name, previous.name) if name.started_on
      end
    end

    def year_sections
      entries.group_by { |entry| PartialDate.year(entry.date) }.map do |year, in_year|
        in_year = in_year.sort_by.with_index { |entry, index| [ entry.date, index ] }
        in_year.reverse! if order == "newest"
        Section.new(year, in_year, active_in?(year))
      end
    end

    def gaps
      periods.each_cons(2).filter_map do |before, after|
        if before.ended_on && PartialDate.year(after.started_on) - PartialDate.year(before.ended_on) > 1
          Gap.new(before.ended_on, after.started_on)
        end
      end
    end

    def position_of(section)
      section.is_a?(Gap) ? PartialDate.year(section.ended_on) - 0.5 : section.year
    end

    def active_in?(year)
      periods.none? || periods.any? { |period| period.cover?(year.to_s) }
    end

    def periods
      creator.periods.to_a
    end
end
