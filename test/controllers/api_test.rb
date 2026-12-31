require "test_helper"

class ApiTest < ActionDispatch::IntegrationTest
  test "an agent registers a creator and a work, then renames the creator" do
    post creators_path, headers: bearer("write-token"), as: :json, params: { creator: {
      kind: "person", occupation: "俳優", names_attributes: [ { name: "水瀬 はな", started_on: "2008" } ], periods_attributes: [ { started_on: "2008" } ] } }
    assert_response :created
    creator = response.parsed_body
    assert_equal [ "メンバー", "Claude" ], creator.values_at("editor", "edited_via")

    post works_path, headers: bearer("write-token"), as: :json, params: { work: {
      title: "冬の客", kind: "stage", releases_attributes: [ { released_on: "2016年12月", release_type: "staged" } ], credits_attributes: [ { creator_id: creator["id"], role: "主演" } ],
      links_attributes: [ { url: "https://example.com/" } ] } }
    assert_response :created
    assert_equal "2016-12", response.parsed_body["released_on"]

    patch creator_path(creator["id"]), headers: bearer("write-token"), as: :json, params: { creator: {
      names_attributes: [ { id: creator["names"][0]["id"], ended_on: "2020" }, { name: "水瀬 華子", started_on: "2021" } ] } }
    assert_response :success
    assert_equal [ "水瀬 華子", 2 ], [ response.parsed_body["name"], response.parsed_body["names"].size ]

    get works_path(q: "華子"), headers: bearer("read-token")
    assert_equal [ "水瀬 はな", "水瀬 華子" ], response.parsed_body["works"][0]["credits"][0].values_at("credited_name", "creator_name")
    assert_nil response.parsed_body["next_page"]

    get creator_path(creator["id"]), headers: bearer("read-token")
    assert_equal [ "主演" ], response.parsed_body["works"][0]["roles"]

    delete creator_path(creator["id"]), headers: bearer("write-token")
    assert_response :forbidden
    delete creator_path(creator["id"]), headers: bearer("delete-token")
    assert_response :no_content
    get creator_path(creator["id"]), headers: bearer("read-token")
    assert_response :not_found
  end

  test "an agent records someone joining and leaving a group" do
    member = create_actor
    post creators_path, headers: bearer("write-token"), as: :json, params: { creator: {
      kind: "group", names_attributes: [ { name: "夜行バス" } ], memberships_attributes: [ { member_id: member.id, started_on: "2011" } ] } }
    assert_response :created
    group = response.parsed_body

    patch creator_path(group["id"]), headers: bearer("write-token"), as: :json, params: { creator: {
      memberships_attributes: [ { id: group["memberships"][0]["id"], ended_on: "2016年3月" } ] } }
    assert_equal [ member.id, "2011", "2016-03", "水瀬 華子" ],
      response.parsed_body["memberships"][0].values_at("member_id", "started_on", "ended_on", "member_name")

    get creators_path(q: "水瀬"), headers: bearer("read-token")
    assert_equal "夜行バス", response.parsed_body["creators"][0]["affiliations"][0]["group_name"]

    post creators_path, headers: bearer("write-token"), as: :json, params: { creator: {
      kind: "group", names_attributes: [ { name: "a" } ], memberships_attributes: [ { member_id: 0 } ] } }
    assert_response :unprocessable_entity
    assert_equal [ "メンバーを候補から選んでください" ], response.parsed_body["errors"]
  end

  test "an agent adds and removes a later release" do
    work = create_work("灯台守の手紙", "2010-11")
    patch work_path(work), headers: bearer("write-token"), as: :json, params: { work: {
      releases_attributes: [ { released_on: "2013-09", release_type: "released", label: "文庫版" } ] } }
    assert_equal [ "2010-11", "2013-09" ], response.parsed_body["releases"].pluck("released_on")
    assert_equal "2010-11", response.parsed_body["released_on"]

    patch work_path(work), headers: bearer("write-token"), as: :json, params: { work: {
      releases_attributes: [ { id: response.parsed_body["releases"][0]["id"], _destroy: true } ] } }
    assert_equal "2013-09", response.parsed_body["released_on"]
  end

  test "reports errors as JSON" do
    post works_path, headers: bearer("write-token"), as: :json, params: { work: { title: "", releases_attributes: [ { released_on: "いつか" } ] } }
    assert_response :unprocessable_entity
    assert_equal 2, response.parsed_body["errors"].size

    post works_path, headers: bearer("write-token"), as: :json, params: { nonsense: 1 }
    assert_response :bad_request

    get work_path(0), headers: bearer("read-token")
    assert_response :not_found
  end

  test "names the keys it doesn't know and saves nothing" do
    assert_no_difference -> { Work.count } do
      { { work: { title: "a", release_type: "opened" } } => "work.release_type",
        { work: { title: "a", releases_attributes: [ { released_on: "2024" }, { released_on: "2025", date: "x" } ] } } => "work.releases_attributes[1].date",
        { work: { title: "a", releases_attributes: "2024" } } => "work.releases_attributes",
        { work: { title: { ja: "a" } } } => "work.title",
        { work: { released_on: "2024" } } => "work.released_on",
        { work: { title: "a" }, kind: "film" } => "kind" }.each do |body, key|
        post works_path, headers: bearer("write-token"), as: :json, params: body
        assert_response :bad_request
        assert_equal [ "知らない項目があります: #{key}" ], response.parsed_body["errors"]
      end

      post works_path, headers: bearer("write-token"), as: :json, params: { title: "a" }
      assert_response :bad_request
    end

    get works_path(yaer: 2024), headers: bearer("read-token")
    assert_response :bad_request
  end

  test "read tokens can't write, and no token reaches account settings" do
    assert_no_difference -> { Work.count } do
      post works_path, headers: bearer("read-token"), as: :json, params: { work: { title: "a" } }
    end
    assert_response :forbidden

    post access_tokens_path, headers: bearer("write-token"), as: :json, params: { access_token: { name: "x", permission: "write" } }
    assert_response :forbidden

    get works_path, headers: bearer("wrong")
    assert_response :unauthorized
    get works_path(format: :json)
    assert_response :unauthorized
  end

  test "a bad token isn't rescued by a session" do
    sign_in_as :admin
    get works_path, headers: bearer("wrong")
    assert_response :unauthorized
  end

  test "pages through long lists" do
    51.times { |i| Work.create!(title: "作品#{i}") }
    get works_path, headers: bearer("read-token")
    assert_equal [ 50, 2 ], [ response.parsed_body["works"].size, response.parsed_body["next_page"] ]
    get works_path(page: 2), headers: bearer("read-token")
    assert_equal [ 1, nil ], [ response.parsed_body["works"].size, response.parsed_body["next_page"] ]
  end
end
