module CreatorsHelper
  def chronicle_event_text(entry)
    case entry.type
    when :debut    then "活動開始"
    when :comeback then "活動再開"
    when :ending   then t(entry.detail, scope: "creator.endings")
    when :rename   then "「#{entry.detail}」から「#{entry.subject.name}」に改名"
    when :new_name then "「#{entry.subject.name}」名義の使用開始"
    end
  end

  def gap_text(gap)
    "#{partial_date(gap.started_on)}から#{partial_date(gap.ended_on)}まで活動なし"
  end
end
