require "test_helper"

class DuplicatesTest < ActionDispatch::IntegrationTest
  setup { @creator = create_actor }

  test "the form asks before registering a namesake" do
    sign_in_as :member
    attributes = { kind: "person", names_attributes: { "0" => { name: "水瀬　華子" } } }

    assert_no_difference -> { Creator.count } do
      post creators_path, params: { creator: attributes }
    end
    assert_response :unprocessable_entity
    assert_select ".panel a[href=?]", creator_path(@creator)
    assert_select "button[name=allow_similar]"

    post creators_path, params: { creator: attributes, allow_similar: "1" }
    assert_redirected_to creator_path(Creator.last)
    follow_redirect!
    assert_select "a[href=?]", new_creator_merge_path(Creator.last, other_id: @creator.id)
  end

  test "the API answers with the candidates" do
    create_work("冬の客", "2016", @creator)
    body = { work: { title: "冬の客", kind: "film" } }

    post works_path, headers: bearer("write-token"), as: :json, params: body
    assert_response :conflict
    assert_equal [ "冬の客", "2016" ], response.parsed_body["similar"][0].values_at("title", "released_on")

    post works_path, headers: bearer("write-token"), as: :json, params: body.merge(allow_similar: false)
    assert_response :conflict
    post works_path, headers: bearer("write-token"), as: :json, params: body.merge(allow_similar: true)
    assert_response :created

    post creators_path, headers: bearer("write-token"), as: :json, params: { creator: { names_attributes: [ { name: "水瀬華子" } ] } }
    assert_response :conflict
    assert_equal @creator.id, response.parsed_body["similar"][0]["id"]
  end

  test "merging, after a look at what will happen" do
    sign_in_as :member
    other = Creator.create!(names_attributes: [ { name: "別名" } ])
    group = Creator.create!(kind: "group", names_attributes: [ { name: "夜行バス" } ])

    get new_creator_merge_path(@creator)
    assert_response :success
    get new_creator_merge_path(@creator, other_id: other.id)
    assert_select ".facts__detail", /別名/

    [ group, @creator ].each do |wrong|
      post creator_merge_path(@creator), params: { other_id: wrong.id }
      assert_redirected_to new_creator_merge_path(@creator)
    end

    other.trash
    post creator_merge_path(@creator), params: { other_id: other.id }
    assert_redirected_to new_creator_merge_path(@creator)
    post creator_merge_path(other), params: { other_id: @creator.id }
    assert_response :not_found
    other.restore

    post creator_merge_path(@creator), params: { other_id: other.id }
    assert_redirected_to creator_path(@creator)
    assert other.reload.trashed?

    works = 2.times.map { create_work("冬の客", "2016") }
    get new_work_merge_path(works.first, other_id: works.last.id)
    assert_response :success
    post work_merge_path(works.first), params: { other_id: works.last.id }
    assert_redirected_to work_path(works.first)
  end

  test "tokens can't merge" do
    other = Creator.create!(names_attributes: [ { name: "別名" } ])
    post creator_merge_path(@creator), headers: bearer("delete-token"), as: :json, params: { other_id: other.id }
    assert_response :forbidden
    assert_not other.reload.trashed?
  end

  test "allow_similar given as text means what it says" do
    sign_in_as :member
    assert_no_difference -> { Creator.count } do
      post creators_path, params: { creator: { names_attributes: { "0" => { name: "水瀬　華子" } } }, allow_similar: "0" }
    end
    assert_response :unprocessable_entity
  end
end
