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

  test "invalid forms come back with messages" do
    post works_path, params: { work: { title: "x", kind: "film", credits_attributes: { "0" => { creator_id: "", role: "主演" } } } }
    assert_response :unprocessable_entity
    assert_select ".form__errors li", "クレジットの表現者を候補から選んでください"

    post creators_path, params: { creator: { kind: "person", names_attributes: { "0" => { name: "" } } } }
    assert_response :unprocessable_entity
    assert_select ".form__errors li", "名義を入力してください"
  end
end
