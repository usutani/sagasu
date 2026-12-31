require "test_helper"

class PagesTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as :member
    @creator = create_actor
    @work = create_work("海辺の教室", "2009-07", @creator)
  end

  test "pages render" do
    [ root_path, works_path(q: "水瀬"), work_path(@work), new_work_path(creator_id: @creator), edit_work_path(@work),
      creators_path, creator_path(@creator), creator_path(@creator, order: "oldest"), new_creator_path, edit_creator_path(@creator),
      names_path(q: "水瀬"), users_path, profile_path ].each do |path|
      get path
      assert_response :success, path
      assert_no_match(/translation missing/i, response.body, path)
    end
  end

  test "creator page shows the rename" do
    get creator_path(@creator)
    assert_select ".chronicle__event", "「水瀬 はな」から「水瀬 華子」に改名"
    assert_select ".chronicle__detail", "出演・水瀬 はな名義"
  end

  test "group and member pages show the membership, under the name of the time" do
    group = Creator.create!(kind: "group", names_attributes: [ { name: "夜行バス" } ],
      memberships_attributes: [ { member_id: @creator.id, role: "ボーカル", started_on: "2011", ended_on: "2016" } ])

    get creator_path(group)
    assert_select ".facts__detail a", "水瀬 華子"
    assert_select ".chronicle__event", "水瀬 はなが加入"
    assert_select ".chronicle__event", "水瀬 華子が脱退"

    get creator_path(@creator)
    assert_select ".facts__detail a", "夜行バス"
    assert_select ".chronicle__event", "「夜行バス」に加入"
    assert_select ".chronicle__event", "「夜行バス」を脱退"

    get edit_creator_path(group)
    assert_response :success
  end

  test "every release shows on the work and the chronicle" do
    @work.update!(releases_attributes: [ { released_on: "2012-03", release_type: "released", label: "DVD" } ])

    get work_path(@work)
    assert_select ".record__date", 2
    get works_path(year: "2012")
    assert_select ".chronicle__year", "2009"
    assert_select ".chronicle__detail", "その後 2012年3月 DVD 発売"
    get creator_path(@creator)
    assert_select ".chronicle__title", { text: "海辺の教室", count: 2 }
    assert_select ".chronicle__detail", "DVD 発売・出演・水瀬 はな名義"
  end

  test "a long chronicle takes no more queries than a short one" do
    get creator_path(@creator)
    before = count_queries { get creator_path(@creator) }
    5.times { |i| create_work("作品#{i}", "2010", @creator, Creator.create!(names_attributes: [ { name: "共演#{i}" } ])) }
    assert_equal before, count_queries { get creator_path(@creator) }
  end

  test "invalid forms come back with messages" do
    post works_path, params: { work: { title: "x", kind: "film", credits_attributes: { "0" => { creator_id: "", role: "主演" } } } }
    assert_response :unprocessable_entity
    assert_select ".form__errors li", "クレジットの表現者を候補から選んでください"

    post creators_path, params: { creator: { kind: "person", names_attributes: { "0" => { name: "" } } } }
    assert_response :unprocessable_entity
    assert_select ".form__errors li", "名義を入力してください"
  end

  private
    def count_queries(&block)
      queries = []
      counter = ->(*, payload) { queries << payload[:sql] unless payload[:name] == "SCHEMA" }
      ActiveSupport::Notifications.subscribed(counter, "sql.active_record", &block)
      queries.size
    end
end
