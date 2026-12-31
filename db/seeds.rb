# Fictional sample data for development. Safe to run more than once.
return if Rails.env.production? || User.any?

Account.set_up(name: "管理者", email_address: "admin@example.com", password: "password")

hanako = Creator.create!(kind: "person", occupation: "俳優",
  names_attributes: [
    { name: "水瀬 はな", reading: "みなせ はな", started_on: "2008-04", ended_on: "2015-03" },
    { name: "水瀬 華子", reading: "みなせ はなこ", started_on: "2015-04" } ],
  periods_attributes: [
    { started_on: "2008-04", ended_on: "2017-12", ending: "hiatus" },
    { started_on: "2021-06" } ],
  links_attributes: [ { url: "https://example.com/minase", label: "公式サイト" } ])

writer = Creator.create!(kind: "person", occupation: "作家",
  names_attributes: [ { name: "遠野 律", reading: "とおの りつ" } ],
  periods_attributes: [ { started_on: "2005" } ])

vocalist, guitarist, drummer = [ [ "三崎 灯", "みさき あかり", "歌手" ], [ "久我 透", "くが とおる", "ギタリスト" ], [ "東 弥生", "あずま やよい", "ドラマー" ] ].map do |name, reading, occupation|
  Creator.create!(kind: "person", occupation: occupation, names_attributes: [ { name: name, reading: reading } ])
end

band = Creator.create!(kind: "group", occupation: "バンド",
  names_attributes: [ { name: "夜行バス", reading: "やこうばす" } ],
  periods_attributes: [ { started_on: "2011", ended_on: "2019-03-31", ending: "disbandment" } ],
  memberships_attributes: [
    { member: vocalist, role: "ボーカル", started_on: "2011" },
    { member: guitarist, role: "ギター", started_on: "2011", ended_on: "2014-08" },
    { member: drummer, role: "ドラム", started_on: "2012-05" } ],
  links_attributes: [ { url: "https://example.com/yakoubus", label: "公式サイト" } ])

[
  [ "海辺の教室", "tv", "2009-07", "broadcast", [ [ hanako, "出演" ] ] ],
  [ "灯台守の手紙", "book", "2010-11", "released", [ [ writer, "著者" ] ] ],
  [ "灯台守の手紙", "film", "2013-10-12", "opened", [ [ hanako, "主演" ], [ writer, "原作" ], [ band, "主題歌" ] ] ],
  [ "はじめての始発", "music", "2012-02", "released", [ [ band, "演奏" ] ] ],
  [ "冬の客", "stage", "2016-12", "staged", [ [ hanako, "主演" ] ] ],
  [ "終点まで", "music", "2019-03", "released", [ [ band, "演奏" ] ] ],
  [ "午前四時の台所", "tv", "2022-01", "broadcast", [ [ hanako, "主演" ], [ writer, "脚本" ] ] ],
  [ "川を渡る", "book", "2024", "released", [ [ writer, "著者" ] ] ],
  [ "夜明けの駅", "film", "2025-05-16", "opened", [ [ hanako, "出演" ] ] ],
  [ "未発表デモ集", "music", nil, nil, [ [ band, "演奏" ] ] ]
].each do |title, kind, released_on, release_type, credits|
  Work.create!(title: title, kind: kind, releases_attributes: (released_on ? [ { released_on: released_on, release_type: release_type } ] : []),
    credits_attributes: credits.map { |creator, role| { creator: creator, role: role } })
end

Work.find_by!(title: "灯台守の手紙", kind: "book").update!(releases_attributes: [ { released_on: "2013-09", release_type: "released", label: "文庫版" } ])
Work.find_by!(title: "夜明けの駅").update!(releases_attributes: [ { released_on: "2025-11", release_type: "streamed" } ])
