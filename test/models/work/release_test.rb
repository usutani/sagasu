require "test_helper"

class Work::ReleaseTest < ActiveSupport::TestCase
  setup { @work = create_work("灯台守の手紙", "2010-11") }

  test "the work follows its first release" do
    @work.update!(releases_attributes: [ { released_on: "2013" }, { released_on: "2009年12月" } ])
    assert_equal "2009-12", @work.reload.released_on

    @work.update!(releases_attributes: @work.releases.map { |release| { id: release.id, _destroy: true } })
    assert_nil @work.reload.released_on
  end

  test "is found by the year of any release" do
    @work.update!(releases_attributes: [ { released_on: "2013" } ])
    assert_equal [ @work ], Work.released_in("2010").to_a
    assert_equal [ @work ], Work.released_in("2013").to_a
    assert_equal %w[ 2013 2010 ], Work::Release.years
  end

  test "rejects repeats, and details without a date" do
    assert_not @work.update(releases_attributes: [ { released_on: "2010-11" } ])
    assert @work.reload.update(releases_attributes: [ { released_on: "2010-11", label: "電子版" } ])
    assert_not @work.reload.update(releases_attributes: [ { label: "文庫版" } ])
  end
end
