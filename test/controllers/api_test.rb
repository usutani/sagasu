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

  test "lists narrow down by kind and year, in either order" do
    { "a" => [ "film", "2010" ], "b" => [ "book", "2010" ], "c" => [ "film", "2012" ] }.each do |title, (kind, date)|
      Work.create!(title: title, kind: kind, releases_attributes: [ { released_on: date } ])
    end
    { { kind: "film" } => %w[ c a ], { year: "2010" } => %w[ b a ], { order: "oldest" } => %w[ a b c ] }.each do |query, titles|
      get works_path(query), headers: bearer("read-token")
      assert_equal titles, response.parsed_body["works"].pluck("title"), query.inspect
    end

    create_actor
    Creator.create!(kind: "group", names_attributes: [ { name: "夜行バス" } ])
    get creators_path(kind: "group"), headers: bearer("read-token")
    assert_equal [ "夜行バス" ], response.parsed_body["creators"].pluck("name")
  end

  test "a creator comes with everything known, each work counted once" do
    creator = create_actor
    creator.links.create!(url: "https://example.com/", label: "公式")
    work = create_work("冬の客", "2016", creator, Creator.create!(names_attributes: [ { name: "遠野 律" } ]))
    work.credits.create!(creator: creator, role: "監督")
    work.credits.second.update!(role: "音楽")
    work.links.create!(url: "https://example.org/")

    get creator_path(creator), headers: bearer("read-token")
    body = response.parsed_body
    assert_equal [ [ "https://example.com/", "公式" ] ], body["links"].map { |link| link.values_at("url", "label") }
    assert_equal [ [ "2008-04", "2017-12", "hiatus" ], [ "2021-06", nil, nil ] ], body["periods"].map { |period| period.values_at("started_on", "ended_on", "ending") }
    assert_equal [ [ "冬の客", [ "出演", "監督" ] ] ], body["works"].map { |found| found.values_at("title", "roles") }

    get creators_path(q: "水瀬"), headers: bearer("read-token")
    assert_equal [ 1 ], response.parsed_body["creators"].pluck("works_count")
    get work_path(work), headers: bearer("read-token")
    assert_equal [ "https://example.org/" ], response.parsed_body["links"].pluck("url")
  end

  test "answers with what was saved, in order" do
    post works_path, headers: bearer("write-token"), as: :json, params: { work: { title: "a", releases_attributes: [ { released_on: "2012" }, { released_on: "2010" } ] } }
    assert_equal %w[ 2010 2012 ], response.parsed_body["releases"].pluck("released_on")
    patch work_path(response.parsed_body["id"]), headers: bearer("write-token"), as: :json, params: { work: { releases_attributes: [ { released_on: "2008" } ] } }
    assert_equal %w[ 2008 2010 2012 ], response.parsed_body["releases"].pluck("released_on")

    post creators_path, headers: bearer("write-token"), as: :json, params: { creator: { names_attributes: [ { name: "後", started_on: "2012" }, { name: "先", started_on: "2010" } ] } }
    assert_equal %w[ 先 後 ], response.parsed_body["names"].pluck("name")
    patch creator_path(response.parsed_body["id"]), headers: bearer("write-token"), as: :json, params: { creator: { names_attributes: [ { name: "最初", started_on: "2008" } ] } }
    assert_equal %w[ 最初 先 後 ], response.parsed_body["names"].pluck("name")
  end

  test "rejects rows that aren't objects" do
    assert_no_difference -> { Work.count } do
      post works_path, headers: bearer("write-token"), as: :json, params: { work: { title: "a", releases_attributes: [ { released_on: "2024" }, "2025" ] } }
    end
    assert_response :bad_request
  end

  test "a full last page has no next one" do
    50.times { |i| Work.create!(title: "作品#{i}") }
    get works_path, headers: bearer("read-token")
    assert_equal [ 50, nil ], [ response.parsed_body["works"].size, response.parsed_body["next_page"] ]
  end
end
