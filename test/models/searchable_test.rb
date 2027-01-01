require "test_helper"

class SearchableTest < ActiveSupport::TestCase
  test "case, width and the dot between names don't matter" do
    creator = Creator.create!(occupation: " 　", names_attributes: [ { name: " Émile　 Ｍ ", reading: "ｴﾐｰﾙ・ｴﾑ" } ])
    assert_equal [ "Émile M", "えみーる・えむ", nil ], [ creator.name.unicode_normalize(:nfkc), creator.reading, creator.occupation ]
    [ "émile", "ÉMILE", "エミール", "ｴﾐｰﾙ", "エミールエム", "ｍ" ].each { |query| assert_equal [ creator ], Creator.matching(query).to_a, query }
  end

  test "similar means the whole name, taken literally" do
    creator = named("100%")
    [ "100点", "あ100%", "100%あ" ].each { |name| named(name) }
    assert_empty creator.similar
    assert_empty Creator.new.similar
  end

  test "works are found and compared by reading too" do
    work = Work.create!(title: " 灯台守の手紙 ", reading: "ﾄｳﾀﾞｲﾓﾘ　ノ テガミ", kind: "film")
    assert_equal [ "灯台守の手紙", "とうだいもり の てがみ" ], [ work.title, work.reading ]
    assert_equal [ work ], Work.search("トウダイモリ").to_a

    other = Work.create!(title: "燈台守", reading: "とうだいもりのてがみ", kind: "film")
    assert_equal [ other ], work.similar
    other.trash
    assert_empty work.similar
  end

  test "a work of unknown kind may be the same as any" do
    film, book, other = %w[ film book other ].map { |kind| Work.create!(title: "冬の客", kind: kind) }
    assert_equal [ other ], film.similar
    assert_equal [ other ], book.similar
    assert_equal [ book, film ], other.similar
  end

  private
    def named(name)
      Creator.create!(names_attributes: [ { name: name } ])
    end
end
