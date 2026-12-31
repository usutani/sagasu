require "test_helper"

class ApiTest < ActionDispatch::IntegrationTest
  test "an agent registers a creator and a work, then renames the creator" do
    post creators_path, headers: bearer("write-token"), as: :json, params: { creator: {
      kind: "person", occupation: "俳優", names_attributes: [ { name: "水瀬 はな", started_on: "2008" } ], periods_attributes: [ { started_on: "2008" } ] } }
    assert_response :created
    creator = response.parsed_body
    assert_equal [ "メンバー", "Claude" ], creator.values_at("editor", "edited_via")

    post works_path, headers: bearer("write-token"), as: :json, params: { work: {
      title: "冬の客", kind: "stage", released_on: "2016年12月", credits_attributes: [ { creator_id: creator["id"], role: "主演" } ],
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
    assert_response :no_content
  end

  test "reports errors as JSON" do
    post works_path, headers: bearer("write-token"), as: :json, params: { work: { title: "", released_on: "いつか" } }
    assert_response :unprocessable_entity
    assert_equal 2, response.parsed_body["errors"].size

    post works_path, headers: bearer("write-token"), as: :json, params: { nonsense: 1 }
    assert_response :bad_request

    get work_path(0), headers: bearer("read-token")
    assert_response :not_found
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
