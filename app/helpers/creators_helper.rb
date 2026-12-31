module CreatorsHelper
  def chronicle_event_text(entry)
    case entry.type
    when :debut    then "活動開始"
    when :comeback then "活動再開"
    when :ending   then t(entry.detail, scope: "creator.endings")
    when :rename   then "「#{entry.detail}」から「#{entry.subject.name}」に改名"
    when :new_name then "「#{entry.subject.name}」名義の使用開始"
    when :members_joined then safe_join([ links_as_of(entry.date, entry.subject.map(&:member)), "が加入" ])
    when :members_left   then safe_join([ links_as_of(entry.date, entry.subject.map(&:member)), "が脱退" ])
    when :joined then safe_join([ "「", links_as_of(entry.date, [ entry.subject.group ]), "」に加入" ])
    when :left   then safe_join([ "「", links_as_of(entry.date, [ entry.subject.group ]), "」を脱退" ])
    end
  end

  # Links under the names used at the time.
  def links_as_of(date, creators)
    safe_join creators.map { |creator| link_to(creator.name_on(date).name, creator) }, "、"
  end

  def gap_text(gap)
    "#{partial_date(gap.started_on)}から#{partial_date(gap.ended_on)}まで活動なし"
  end
end
