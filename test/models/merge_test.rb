require "test_helper"

class MergeTest < ActiveSupport::TestCase
  setup { @kept = create_actor }

  test "finds the same name or reading, whatever the spacing or kana, but not part of one" do
    same = Creator.create!(names_attributes: [ { name: "水瀬華子" } ])
    homophone = Creator.create!(names_attributes: [ { name: "皆瀬 花", reading: "ミナセ　ハナ" } ])
    Creator.create!(names_attributes: [ { name: "水瀬" } ])
    Creator.create!(kind: "group", names_attributes: [ { name: "水瀬 華子" } ])

    assert_equal [ same, homophone ].sort_by(&:id), @kept.reload.similar.sort_by(&:id)
    same.trash
    assert_equal [ homophone ], @kept.similar
  end

  test "works of another kind share titles without being similar" do
    film = create_work("灯台守の手紙", "2013")
    book = Work.create!(title: "灯台守の手紙", kind: "book")
    again = create_work("灯台守の 手紙", nil)
    assert_equal [ again ], film.similar
    assert_empty book.similar
  end

  test "a creator absorbs the names, credits, groups and links of a duplicate" do
    duplicate = Creator.create!(note: "別のメモ",
      names_attributes: [ { name: "水瀬はな", note: "旧芸名" }, { name: "MINASE", started_on: "2010" } ],
      periods_attributes: [ { started_on: "1999" } ], links_attributes: [ { url: "https://example.com/" } ])
    shared = create_work("共通", "2010", @kept, duplicate)
    only = create_work("片方", "2012", duplicate)
    only.credits.first.update!(name: duplicate.names.detect { |name| name.name == "水瀬はな" })
    group = Creator.create!(kind: "group", names_attributes: [ { name: "夜行バス" } ], memberships_attributes: [ { member_id: duplicate.id, started_on: "2011" } ])

    @kept.reload.absorb duplicate.reload
    @kept.reload

    assert_equal [ "MINASE", "水瀬 はな", "水瀬 華子" ], @kept.names.map(&:name).sort
    assert_equal "水瀬 華子", @kept.name
    assert_equal "旧芸名", @kept.names.detect { |name| name.name == "水瀬 はな" }.note
    assert_equal [ @kept.id ], shared.reload.credits.map(&:creator_id)
    assert_equal [ [ @kept.id, "水瀬 はな" ] ], only.reload.credits.map { |credit| [ credit.creator_id, credit.name.name ] }
    assert_equal [ @kept ], group.reload.memberships.map(&:member)
    assert_equal %w[ 2008-04 2021-06 ], @kept.periods.map(&:started_on)
    assert_equal [ "https://example.com/", "別のメモ", "俳優" ], [ @kept.links.first.url, @kept.note, @kept.occupation ]
    assert duplicate.reload.trashed?
    assert_equal 2, duplicate.names.size
    assert_includes Creator.kept.matching("minase"), @kept
  end

  test "a work absorbs the dates and credits of a duplicate" do
    other = Creator.create!(names_attributes: [ { name: "遠野 律" } ])
    kept = create_work("冬の客", "2016", @kept)
    duplicate = create_work("冬の客", "2016-12", @kept, other)
    duplicate.update!(releases_attributes: [ { released_on: "2018", label: "DVD" } ])
    other.trash

    kept.absorb duplicate.reload
    kept.reload

    assert_equal [ [ "2016-12", nil ], [ "2018", "DVD" ] ], kept.releases.map { |release| [ release.released_on, release.label ] }
    assert_equal "2016-12", kept.released_on
    assert_equal [ @kept.id, other.id ], kept.credits.map(&:creator_id)
    assert_equal 2, duplicate.reload.credits.size
    assert duplicate.trashed?
  end

  test "what a creator already says wins, and only the blanks are filled in" do
    kept = Creator.create!(note: "元のメモ", names_attributes: [ { name: "遠野 律", reading: "とおの りつ", note: "本名" }, { name: "RITSU", ended_on: "2009" }, { name: "りつ" } ],
      links_attributes: [ { url: "https://example.com/", label: "公式" } ])
    duplicate = Creator.create!(occupation: "作家", note: "別のメモ",
      names_attributes: [ { name: "遠野律", reading: "えんの りつ", note: "筆名", started_on: "2010" }, { name: "RITSU", started_on: "2001", ended_on: "2005", reading: "リツ" }, { name: "りつ", started_on: "1999", ended_on: "2000" } ],
      links_attributes: [ { url: "https://example.com/", label: "別の名前" }, { url: "https://example.org/", label: "ブログ" }, { url: "https://example.org/", label: "重複" } ])

    kept.absorb duplicate
    kept.reload

    assert_equal [ [ "RITSU", "りつ", nil, nil, "2009" ], [ "りつ", nil, nil, "1999", "2000" ], [ "遠野 律", "とおの りつ", "本名", "2010", nil ] ],
      kept.names.map { |name| [ name.name, name.reading, name.note, name.started_on, name.ended_on ] }.sort_by(&:first)
    assert_equal [ "作家", "元のメモ\n\n別のメモ" ], [ kept.occupation, kept.note ]
    assert_equal [ [ "https://example.com/", "公式" ], [ "https://example.org/", "ブログ" ] ], kept.links.order(:id).pluck(:url, :label)

    kept.absorb Creator.create!(occupation: "歌手", note: "元のメモ\n\n別のメモ", names_attributes: [ { name: "a" } ])
    assert_equal [ "作家", "元のメモ\n\n別のメモ" ], [ kept.reload.occupation, kept.note ]
  end

  test "credits keep their roles and aren't repeated" do
    duplicate = Creator.create!(names_attributes: [ { name: "水瀬華子" } ])
    work = create_work("冬の客", "2016", @kept)
    [ "出演", "監督", nil ].each { |role| work.credits.create!(creator: duplicate, role: role) }

    @kept.absorb duplicate.reload
    assert_equal [ [ @kept.id, "出演" ], [ @kept.id, "監督" ] ], work.credits.reload.pluck(:creator_id, :role)
  end

  test "a repeated credit passes on the name it was under" do
    duplicate = Creator.create!(names_attributes: [ { name: "HANAKO" } ])
    work = create_work("冬の客", "2016", @kept)
    work.credits.create!(creator: duplicate, name: duplicate.names.first, role: "出演")

    @kept.absorb duplicate.reload
    assert_equal "HANAKO", work.credits.reload.sole.credited_name.name

    another = Creator.create!(names_attributes: [ { name: "MINASE" } ])
    work.credits.create!(creator: another, name: another.names.first)
    @kept.absorb another.reload
    assert_equal "HANAKO", work.credits.reload.sole.credited_name.name
  end

  test "groups absorb members, and rejoining stays separate" do
    group, duplicate = 2.times.map { Creator.create!(kind: "group", names_attributes: [ { name: "夜行バス" } ]) }
    other = Creator.create!(names_attributes: [ { name: "遠野 律" } ])
    group.memberships.create!(member: @kept, started_on: "2011")
    duplicate.memberships.create!(member: @kept, started_on: "2011", ended_on: "2016", role: "ボーカル")
    duplicate.memberships.create!(member: @kept, started_on: "2020")
    duplicate.memberships.create!(member: other, started_on: "2012")

    group.absorb duplicate.reload
    assert_equal [ [ @kept.id, "2011", "2016", "ボーカル" ], [ other.id, "2012", nil, nil ], [ @kept.id, "2020", nil, nil ] ],
      group.memberships.reload.map { |membership| [ membership.member_id, membership.started_on, membership.ended_on, membership.role ] }
  end

  test "what a membership already says wins" do
    group = Creator.create!(kind: "group", names_attributes: [ { name: "夜行バス" } ])
    duplicate = Creator.create!(names_attributes: [ { name: "水瀬華子" } ])
    group.memberships.create!(member: @kept, started_on: "2011", ended_on: "2015", role: "ギター")
    group.memberships.create!(member: duplicate, started_on: "2011", ended_on: "2016", role: "ボーカル")

    @kept.absorb duplicate.reload
    assert_equal [ [ @kept.id, "2015", "ギター" ] ], group.memberships.reload.pluck(:member_id, :ended_on, :role)
  end

  test "a group that was a member of its duplicate doesn't end up in itself" do
    group, duplicate = 2.times.map { Creator.create!(kind: "group", names_attributes: [ { name: "夜行バス" } ]) }
    duplicate.memberships.create!(member: group)
    group.absorb duplicate.reload
    assert_empty group.reload.memberships
    assert_empty group.affiliations
  end

  test "a work tells editions apart and fills in the blanks" do
    kept = Work.create!(title: "灯台守の手紙", kind: "book", releases_attributes: [ { released_on: "2010" }, { released_on: "2012", release_type: "announced" } ])
    duplicate = Work.create!(title: "灯台守の手紙", kind: "book", reading: "とうだいもりのてがみ", releases_attributes: [
      { released_on: "2010", release_type: "released" }, { released_on: "2010", label: "文庫版" }, { released_on: "2012", release_type: "released" } ])
    name = @kept.names.first
    duplicate.credits.create!(creator: @kept, name: name, role: "著者")
    duplicate.credits.create!(creator: @kept)

    kept.absorb duplicate.reload
    kept.reload
    assert_equal [ [ "2010", "released", nil ], [ "2010", nil, "文庫版" ], [ "2012", "announced", nil ], [ "2012", "released", nil ] ],
      kept.releases.map { |release| [ release.released_on, release.release_type, release.label ] }
    assert_equal "とうだいもりのてがみ", kept.reading
    assert_equal [ [ name.id, "著者" ] ], kept.credits.pluck(:name_id, :role)

    kept.absorb Work.create!(title: "b", reading: "べつのよみ")
    assert_equal "とうだいもりのてがみ", kept.reload.reading
  end

  test "a repeated credit of a work passes on the name it was under" do
    kept, duplicate = 2.times.map { create_work("冬の客", "2016", @kept) }
    duplicate.credits.sole.update!(name: @kept.names.first)
    kept.absorb duplicate.reload
    assert_equal @kept.names.first, kept.credits.reload.sole.name

    another = create_work("冬の客", "2016", @kept)
    another.credits.sole.update!(name: @kept.names.last)
    kept.absorb another.reload
    assert_equal @kept.names.first, kept.credits.reload.sole.name
  end

  test "nothing changes if merging fails halfway" do
    duplicate = Creator.create!(names_attributes: [ { name: "HANAKO" } ])
    def duplicate.trash = raise("失敗")

    assert_no_difference -> { Creator::Name.count } do
      assert_raises(RuntimeError) { @kept.absorb duplicate }
    end
  end
end
