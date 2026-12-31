require "test_helper"

class WorkTest < ActiveSupport::TestCase
  test "orders by partial dates, unknown last" do
    works = [ nil, "2024-05-12", "2023", "2024-05" ].map { |date| create_work(date.to_s + "作品", date) }
    assert_equal [ "2024-05-12", "2024-05", "2023", nil ], Work.newest_first.map(&:released_on)
    assert_equal %w[ 2024 2023 ], Work::Release.years
    assert_equal 2, Work.released_in("2024").count
    assert_equal 4, works.size
  end

  test "is found by a former name of someone credited" do
    work = create_work("冬の客", "2016", create_actor)
    assert_equal [ work ], Work.search("水瀬はな").to_a
    assert_equal [ work ], Work.search("冬の").to_a
  end

  test "rejects repeated credits, bad dates and unsafe links" do
    creator = create_actor
    credit = { creator_id: creator.id, role: "出演" }

    assert_not Work.new(title: "a", credits_attributes: [ credit, credit ]).valid?
    assert Work.new(title: "a", credits_attributes: [ credit, credit.merge(role: "監督") ]).valid?
    assert_not Work.new(title: "a", releases_attributes: [ { released_on: "2024-13" } ]).valid?
    [ "javascript:alert(1)", "https://", "ftp://example.com", "javascript:alert(1)//\nhttps://example.com" ].each do |url|
      assert_not Work.new(title: "a", links_attributes: [ { url: url } ]).valid?, url
    end
  end

  test "rejects someone else's name in a credit" do
    other = Creator.create!(names_attributes: [ { name: "別人" } ])
    assert_not Work.new(title: "a", credits_attributes: [ { creator_id: create_actor.id, name_id: other.names.first.id } ]).valid?
  end
end
