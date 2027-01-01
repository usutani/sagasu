require "test_helper"

class CreatorTest < ActiveSupport::TestCase
  setup { @creator = create_actor }

  test "goes by the name still in use" do
    assert_equal "水瀬 華子", @creator.name
    assert_equal "みなせ はなこ", @creator.reading
    assert_equal [ "水瀬 はな" ], @creator.former_names.map(&:name)
  end

  test "renaming updates the current name" do
    @creator.reload.update!(names_attributes: [ { id: @creator.names.last.id, ended_on: "2024-03" }, { name: "HANAKO", started_on: "2024-04" } ])
    assert_equal "HANAKO", @creator.reload.name
  end

  test "is found by any name, whatever the spacing, width or kana" do
    [ "水瀬はな", "水瀬　華子", "ミナセハナ", "俳優" ].each { |query| assert_includes Creator.matching(query), @creator, query }
    [ "俳優 水瀬", "華子 はな" ].each { |query| assert_includes Creator.matching(query), @creator, query }
    assert_empty Creator.matching("水瀬 作家")
    assert_empty Creator.matching("%")
  end

  test "needs a name" do
    assert_not Creator.new.valid?
    assert_not @creator.reload.update(names_attributes: @creator.names.map { |name| { id: name.id, _destroy: true } })
  end

  test "rejects periods that end before they start" do
    assert_not @creator.update(periods_attributes: [ { started_on: "2022", ended_on: "2021" } ])
  end

  test "periods may end in the year they start, or have an unknown start" do
    assert @creator.reload.names.build(name: "a", started_on: "2022", ended_on: "2022-05").valid?
    assert @creator.names.build(name: "a", ended_on: "2022").valid?
  end

  test "goes by the name given up last when none is in use" do
    creator = Creator.create!(names_attributes: [ { name: "長く使った名義", started_on: "2001", ended_on: "2020" }, { name: "短く使った名義", started_on: "2010", ended_on: "2012" } ])
    assert_equal "長く使った名義", creator.name
  end

  test "the name adopted last wins where several were in use" do
    creator = Creator.create!(names_attributes: [ { name: "本名", started_on: "2001" }, { name: "筆名", started_on: "2010" } ])
    assert_equal [ "本名", "筆名" ], [ creator.name_on("2005").name, creator.name_on("2015").name ]
  end

  test "credits show the name of the time unless one is recorded" do
    before = create_work("前", "2010", @creator)
    after = create_work("後", "2016-01", @creator)

    assert_equal "水瀬 はな", before.credits.first.credited_name.name
    assert_equal "水瀬 華子", after.credits.first.credited_name.name

    after.credits.first.update!(name: @creator.names.first)
    assert_equal "水瀬 はな", after.reload.credits.first.credited_name.name
  end

  test "chronicle puts works, renames and comebacks on one timeline" do
    create_work("前", "2010", @creator)
    create_work("休止中", "2019", @creator)
    create_work("不明", nil, @creator)
    chronicle = @creator.reload.chronicle(order: "oldest")

    years = chronicle.sections.map { |section| section.is_a?(Creator::Chronicle::Gap) ? :gap : section.year }
    assert_equal [ 2008, 2010, 2015, 2017, 2019, :gap, 2021 ], years
    assert_equal %i[ debut work rename ending work comeback ], chronicle.sections.reject { _1.is_a?(Creator::Chronicle::Gap) }.flat_map(&:entries).map(&:type)
    assert_not chronicle.sections.find { |section| section.try(:year) == 2019 }.active
    assert_equal [ "不明" ], chronicle.undated_works.map(&:title)
  end

  test "destroying leaves the works" do
    work = create_work("前", "2010", @creator)
    work.credits.first.update!(name: @creator.names.first)
    @creator.reload.destroy!
    assert_empty work.reload.credits
  end

  test "periods need a start, and a known ending needs its date" do
    [ { ended_on: "2020" }, { started_on: "2010", ending: "hiatus" }, { started_on: "2010", ended_on: "2020", ending: "x" } ].each do |period|
      assert_not Creator.new(names_attributes: [ { name: "a" } ], periods_attributes: [ period ]).valid?, period.inspect
    end
  end

  test "lists by reading, or by name without one" do
    [ [ "亜", "わ" ], [ "和", "あ" ], [ "い", nil ] ].each { |name, reading| Creator.create!(names_attributes: [ { name: name, reading: reading } ]) }
    assert_equal [ "和", "い", "亜" ], Creator.alphabetically.where.not(id: @creator.id).pluck(:name)
  end

  test "names come in the order they were taken up, undated first" do
    creator = Creator.create!(names_attributes: [ { name: "後", started_on: "2010" }, { name: "先", started_on: "2001" }, { name: "不明" } ])
    assert_equal [ "不明", "先", "後" ], creator.reload.names.map(&:name)
  end

  test "trashing and restoring work on data that has become invalid" do
    @creator.update_columns(kind: "x")
    @creator.trash
    assert @creator.reload.trashed?
    @creator.restore
    assert_not @creator.reload.trashed?
  end

  test "remembers the last editor and whether it was through a token" do
    Current.set(session: nil, access_token: access_tokens(:writer)) { @creator.update!(note: "a") }
    assert_equal [ users(:member), "Claude" ], [ @creator.editor, @creator.edited_via ]
    @creator.update!(note: "b")
    assert_equal [ users(:member), "Claude" ], [ @creator.editor, @creator.edited_via ]
    Current.set(session: users(:admin).sessions.create!) { @creator.update!(note: "c") }
    assert_equal [ users(:admin), nil ], [ @creator.editor, @creator.edited_via ]
  end
end
