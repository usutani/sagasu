require "test_helper"

class Creator::MembershipTest < ActiveSupport::TestCase
  setup do
    @member = create_actor
    @group = Creator.create!(kind: "group", names_attributes: [ { name: "夜行バス" } ])
  end

  test "someone can leave and rejoin" do
    join started_on: "2011", ended_on: "2014"
    join started_on: "2018"

    assert_equal 2, @member.reload.affiliations.size
    assert_equal %i[ joined left joined ], @member.chronicle(order: "oldest").sections.grep(Creator::Chronicle::Section)
      .flat_map(&:entries).map(&:type).select { |type| type.in?(%i[ joined left ]) }
  end

  test "people who join together share an entry" do
    other = Creator.create!(names_attributes: [ { name: "久我 透" } ])
    join started_on: "2011"
    join member_id: other.id, started_on: "2011"

    entries = @group.reload.chronicle.sections.flat_map(&:entries)
    assert_equal [ 2 ], entries.map { |entry| entry.subject.size }
  end

  test "rejects repeats, the group itself, bad ranges, and members of a person" do
    join started_on: "2011"

    assert_not @group.update(memberships_attributes: [ { member_id: @member.id, started_on: "2011" } ])
    assert_not @group.reload.update(memberships_attributes: [ { member_id: @group.id } ])
    assert_not @group.reload.update(memberships_attributes: [ { member_id: @member.id, started_on: "2015", ended_on: "2014" } ])
    assert_not @group.reload.update(kind: "person")
    assert_not @member.update(memberships_attributes: [ { member_id: @group.id } ])
  end

  test "goes away with either side" do
    join started_on: "2011"
    @member.reload.destroy!
    assert_empty @group.reload.memberships

    @member = create_actor
    join started_on: "2012"
    @group.reload.destroy!
    assert_empty @member.reload.affiliations
  end

  test "can still be edited while the member is in the trash" do
    join started_on: "2011"
    @member.trash
    membership = @group.reload.memberships.first
    assert @group.update(memberships_attributes: [ { id: membership.id, ended_on: "2014" } ])
  end

  private
    def join(attributes)
      @group.reload.update!(memberships_attributes: [ { member_id: @member.id, **attributes } ])
    end
end
