require "test_helper"

class PartialDateTest < ActiveSupport::TestCase
  test "normalizes the ways people write dates" do
    { "2024" => "2024", "2024年" => "2024", "2024/5" => "2024-05", "２０２４年５月" => "2024-05",
      "2024.5.3" => "2024-05-03", "2024年5月3日" => "2024-05-03", 2024 => "2024", " " => nil, "春" => "春" }.each do |input, expected|
      actual = PartialDate.normalize(input)
      expected.nil? ? assert_nil(actual) : assert_equal(expected, actual)
    end
  end

  test "validates against the calendar" do
    assert PartialDate.valid?("2024-02-29")
    assert_not PartialDate.valid?("2023-02-29")
    assert_not PartialDate.valid?("2024-13")
    assert_not PartialDate.valid?("春")
    assert_not PartialDate.valid?("2024\n")
  end

  test "compares as finely as both sides allow" do
    assert_equal 0, PartialDate.compare("2024", "2024-05")
    assert_equal(-1, PartialDate.compare("2024-04", "2024-05-01"))
    assert PartialDate.cover?("2008-04", "2015-03", "2015")
    assert_not PartialDate.cover?("2008-04", "2015-03", "2015-04")
  end

  test "covers from the first day to the last, and without end if open" do
    assert PartialDate.cover?("2008-04", "2015-03", "2008-04")
    assert PartialDate.cover?("2008-04", "2015-03", "2015-03")
    assert_not PartialDate.cover?("2008-04", nil, "2008-03")
    assert PartialDate.cover?(nil, nil, "2024")
  end
end
