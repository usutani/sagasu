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

  test "searches for every word, in the title, the people credited or the kind" do
    hanako = create_actor
    ritsu = Creator.create!(names_attributes: [ { name: "遠野 律" } ])
    film = create_work("冬の客", "2016", hanako, ritsu)
    stage = create_work("冬の海", "2018", hanako)
    stage.update!(kind: "stage")
    video = create_work("映画の作り方", "2019")
    video.update!(kind: "video")

    { "水瀬 冬" => [ film, stage ], "冬　水瀬" => [ film, stage ], "水瀬 遠野" => [ film ], "水瀬 華子" => [ film, stage ],
      "水瀬華子 客" => [ film ], "水瀬 映画" => [ film ], "ミナセ 舞台 冬" => [ stage ], "作り方 映像" => [ video ], "配信・映像 映画" => [ video ],
      "映画" => [ video ], "水瀬 夏" => [], "% 冬" => [], "水瀬 ・ 客" => [ film ] }.each do |query, works|
      assert_equal works, Work.search(query).order(:id).to_a, query
    end

    assert_equal [ stage ], Work.kept.where(kind: "stage").search("水瀬 冬").to_a
    hanako.trash
    assert_empty Work.kept.search("水瀬 冬")
    assert_nothing_raised { Work.search(Array.new(3000) { |i| "語#{i}" }.join(" ")).to_a }
  end
end
