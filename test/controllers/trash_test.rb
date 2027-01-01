require "test_helper"

class TrashTest < ActionDispatch::IntegrationTest
  setup do
    @creator = create_actor
    @work = create_work("海辺の教室", "2009-07", @creator)
    @group = Creator.create!(kind: "group", names_attributes: [ { name: "夜行バス" } ], memberships_attributes: [ { member_id: @creator.id, started_on: "2011" } ])
    sign_in_as :member
  end

  test "a trashed creator disappears everywhere and comes back whole" do
    delete creator_path(@creator)
    assert_redirected_to creators_path

    [ creators_path, creator_path(@group), edit_creator_path(@group), work_path(@work), edit_work_path(@work), works_path, names_path(q: "水瀬") ].each do |path|
      get path
      assert_response :success
      assert_no_match "水瀬", response.body, path
    end
    get works_path(q: "水瀬")
    assert_no_match "海辺の教室", response.body
    get creator_path(@creator)
    assert_response :not_found

    # Editing meanwhile must not lose the hidden ties.
    patch work_path(@work), params: { work: { title: "海辺の教室 改" } }
    patch creator_path(@group), params: { creator: { occupation: "バンド" } }

    get trash_path
    assert_select ".table-list__detail", /メンバー/
    patch trash_creator_path(@creator)
    assert_redirected_to creator_path(@creator)
    follow_redirect!
    assert_select ".chronicle__title", "海辺の教室 改"
    assert_select ".facts__detail a", "夜行バス"
  end

  test "a trashed work leaves lists, years and chronicles" do
    delete work_path(@work)
    [ works_path, creator_path(@creator) ].each do |path|
      get path
      assert_no_match "海辺の教室", response.body
    end
    assert_empty Work::Release.years
    get creators_path
    assert_select ".creator-list__count", { text: "0作品", count: 2 }

    patch trash_work_path(@work)
    get works_path
    assert_match "海辺の教室", response.body
  end

  test "only an admin deletes for good" do
    @creator.trash
    delete trash_creator_path(@creator)
    assert_response :forbidden

    sign_in_as :admin
    delete trash_creator_path(@group)
    assert_response :not_found
    delete trash_creator_path(@creator)
    assert_redirected_to trash_path
    assert_not Creator.exists?(@creator.id)
    assert_empty @work.reload.credits
  end

  test "tokens can't reach the trash" do
    @work.trash
    patch trash_work_path(@work), headers: bearer("delete-token")
    assert_response :forbidden
  end

  test "nobody in the trash can be credited or join" do
    @creator.trash
    assert_not Work.new(title: "a", credits_attributes: [ { creator_id: @creator.id } ]).valid?
    assert_not @group.reload.update(memberships_attributes: [ { member_id: @creator.id, started_on: "2020" } ])
  end

  test "the API leaves out what is in the trash, on either side" do
    get creator_path(@creator), headers: bearer("read-token")
    assert_equal [ [ "夜行バス" ], [ "海辺の教室" ] ], [ response.parsed_body["affiliations"].pluck("group_name"), response.parsed_body["works"].pluck("title") ]

    @group.trash
    @work.trash
    get creator_path(@creator), headers: bearer("read-token")
    assert_equal [ [], [] ], response.parsed_body.values_at("affiliations", "works")
    get creator_path(@creator)
    assert_select ".facts__detail a", { text: "夜行バス", count: 0 }

    [ @group, @work ].each(&:restore)
    @creator.trash
    get creator_path(@group), headers: bearer("read-token")
    assert_empty response.parsed_body["memberships"]
    get work_path(@work), headers: bearer("read-token")
    assert_empty response.parsed_body["credits"]
  end

  test "the latest comes first, and only admins see how to delete for good" do
    @work.trash
    travel(1.minute) { @creator.trash }
    get trash_path
    assert_equal [ "水瀬 華子", "海辺の教室" ], css_select(".table-list__main").map { |name| name.text.strip }
    assert_select ".button--danger", 0

    sign_in_as :admin
    get trash_path
    assert_select ".button--danger", 2
  end
end
