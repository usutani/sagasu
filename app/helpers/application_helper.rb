module ApplicationHelper
  def page_title(title)
    content_for :title, "#{title} — sagasu"
  end

  # "2024-05" => "2024年5月"
  def partial_date(value)
    year, month, day = value.to_s.split("-").map(&:to_i)
    [ year && "#{year}年", month && "#{month}月", day && "#{day}日" ].compact.join
  end

  # "2024-05-12" => "5月12日", for use under a year heading.
  def month_and_day(value)
    partial_date(value).sub(/\A\d+年/, "")
  end

  def date_range(started_on, ended_on)
    "#{partial_date(started_on)} – #{partial_date(ended_on)}".strip
  end

  def options_from(scope, keys)
    keys.map { |key| [ t(key, scope: scope), key ] }
  end

  def nav_link_to(label, path, active:)
    link_to label, path, class: class_names("site-header__link", "site-header__link--current": active), aria: { current: ("page" if active) }
  end

  def edited_by(record)
    [ record.editor&.name, (record.edited_via && "#{record.edited_via}経由") ].compact.join("・")
  end

  # Keeps the current filters while changing some of them.
  def filter_path(**changes)
    url_for(request.query_parameters.symbolize_keys.merge(changes).compact_blank.merge(only_path: true))
  end
end
