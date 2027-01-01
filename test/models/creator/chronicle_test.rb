require "test_helper"

class Creator::ChronicleTest < ActiveSupport::TestCase
  test "newest first, or oldest first throughout" do
    creator = create_actor
    create_work("三月", "2010-03", creator)
    create_work("一月", "2010-01", creator)

    assert_equal [ "三月", "一月" ], year(creator, 2010).entries.map { |entry| entry.subject.title }
    assert_equal [ "一月", "三月" ], year(creator, 2010, order: "oldest").entries.map { |entry| entry.subject.title }

    sections = creator.chronicle.sections
    assert_equal [ 2021, :gap, 2017 ], sections.first(3).map { |section| section.try(:year) || :gap }
  end

  test "a break shows only if a whole year went by" do
    { "2018" => 0, "2019" => 1 }.each do |comeback, gaps|
      creator = build(periods_attributes: [ { started_on: "2010", ended_on: "2017" }, { started_on: comeback } ])
      assert_equal gaps, creator.chronicle.sections.grep(Creator::Chronicle::Gap).size, comeback
    end
  end

  test "an ending without a reason is a break if they came back" do
    creator = build(periods_attributes: [ { started_on: "2001", ended_on: "2002", ending: "retirement" }, { started_on: "2004", ended_on: "2005" }, { started_on: "2007", ended_on: "2008" } ])
    endings = entries(creator).select { |entry| entry.type == :ending }
    assert_equal %w[ retirement hiatus finished ], endings.map(&:detail)
  end

  test "a name taken up beside another isn't a rename, and one without a date isn't news" do
    creator = build(names_attributes: [ { name: "本名" }, { name: "筆名", started_on: "2010" }, { name: "愛称" } ])
    assert_equal [ [ :new_name, "筆名" ] ], entries(creator).map { |entry| [ entry.type, entry.subject.name ] }
  end

  test "memberships without dates or in the trash leave no entries" do
    member = build
    group = Creator.create!(kind: "group", names_attributes: [ { name: "夜行バス" } ], memberships_attributes: [ { member_id: member.id } ])
    assert member.reload.chronicle.empty?
    assert group.reload.chronicle.empty?

    group.memberships.first.update!(started_on: "2011", ended_on: "2012")
    assert_equal %i[ joined left ], entries(member).map(&:type)
    assert_equal %i[ members_joined members_left ], entries(group).map(&:type)
    group.trash
    assert_empty entries(member)
  end

  test "someone with works but no known periods counts as active" do
    creator = build
    create_work("冬の客", "2016", creator)
    assert year(creator, 2016).active
  end

  test "isn't empty with only a work of unknown date" do
    creator = build
    assert creator.chronicle.empty?
    work = create_work("冬の客", nil, creator)
    work.credits.create!(creator: creator, role: "監督")
    assert_not creator.reload.chronicle.empty?
    assert_equal [ work ], creator.chronicle.undated_works
  end

  private
    def build(**attributes)
      Creator.create!(names_attributes: [ { name: "遠野 律" } ], **attributes)
    end

    def entries(creator)
      creator.reload.chronicle(order: "oldest").sections.grep(Creator::Chronicle::Section).flat_map(&:entries)
    end

    def year(creator, year, **)
      creator.reload.chronicle(**).sections.find { |section| section.try(:year) == year }
    end
end
