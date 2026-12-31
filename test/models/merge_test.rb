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
end
