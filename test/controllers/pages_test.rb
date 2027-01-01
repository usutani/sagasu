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

  test "pages that don't exist are pages, and forms don't mind stray fields" do
    get work_path(0)
    assert_response :not_found
    assert_equal "text/html", response.media_type
    post works_path, params: { work: { title: "a", kind: "film", stray: "b" } }
    assert_redirected_to work_path(Work.last)
  end

  test "the chronicle turns around, dims what lies outside the periods and dates entries to the day" do
    @work.update!(releases_attributes: [ { id: @work.releases.first.id, released_on: "2009-07-05" } ])
    create_work("休止中", "2019", @creator)
    later = create_work("改名後", "2016", @creator)
    later.releases.first.update!(release_type: "opened")

    get creator_path(@creator, order: "oldest")
    assert_select ".chronicle__year" do |years|
      assert_equal "2008", years.first.text
    end
    assert_select ".chronicle__section--inactive .chronicle__title", "休止中"
    assert_select ".chronicle__date", "7月5日"
    assert_select ".chronicle__detail", { text: "出演", count: 2 }
  end

  test "former members are listed apart" do
    other = Creator.create!(names_attributes: [ { name: "遠野 律" } ])
    group = Creator.create!(kind: "group", names_attributes: [ { name: "夜行バス" } ],
      memberships_attributes: [ { member_id: @creator.id, started_on: "2011", ended_on: "2016" }, { member_id: other.id } ])
    get creator_path(group)
    assert_equal [ "メンバー", "遠野 律", "元メンバー", "水瀬 華子" ], css_select(".facts__term, .facts__detail a").map(&:text)
  end

  test "a work says what someone credited is called now, and who edited it through what" do
    @work.update_columns(editor_id: users(:member).id, edited_via: "Claude")
    get work_path(@work)
    assert_select ".credit-list__name", "水瀬 はな"
    assert_select ".credit-list__current", "現在は水瀬 華子"
    assert_select ".record-footer__edited", /メンバー・Claude経由/
  end

  test "registering a work from a creator credits them" do
    get new_work_path(creator_id: @creator)
    assert_select "input[name*='[creator_id]'][value=?]", @creator.id.to_s
  end

  test "suggestions tell names apart and stop at ten creators" do
    get names_path(q: "水瀬")
    assert_equal [ "現在は水瀬 華子", "俳優" ], css_select(".picker__detail").map(&:text)
    11.times { |i| Creator.create!(names_attributes: [ { name: "候補#{i}" } ]) }
    get names_path(q: "候補")
    assert_select ".picker__option", 10
  end

  test "the next page keeps the filters" do
    51.times { |i| Work.create!(title: "作品#{i}", kind: "book") }
    get works_path(kind: "book", q: "")
    assert_select ".pagination a[href=?]", root_path(kind: "book", page: 2)
  end

  private
    def count_queries(&block)
      queries = []
      counter = ->(*, payload) { queries << payload[:sql] unless payload[:name] == "SCHEMA" }
      ActiveSupport::Notifications.subscribed(counter, "sql.active_record", &block)
      queries.size
    end
end
