require "application_system_test_case"

# Only what needs a real browser. Everything else is covered by the faster tests.
class EverydayTest < ApplicationSystemTestCase
  test "registering a renamed creator, with rows added and removed" do
    sign_in_as :member
    visit new_creator_path

    within_fieldset "名義" do
      fill_in "名義", with: "遠野 りつ"
      fill_in "使用終了", with: "2015-03"
      2.times { click_button "名義を追加" }

      within all(".rows__row", count: 3)[1] do
        fill_in "名義", with: "遠野 律"
        fill_in "使用開始", with: "2015-04"
      end
      within all(".rows__row", count: 3)[2] do
        fill_in "名義", with: "取り消す名義"
        click_button "外す"
      end
      assert_selector ".rows__row", count: 2
    end
    click_button "登録する"

    assert_selector "h1", text: "遠野 律"
    assert_text "「遠野 りつ」から「遠野 律」に改名"
    assert_equal [ "遠野 りつ", "遠野 律" ], Creator.last.names.map(&:name).sort
  end

  test "crediting someone under the name they used, picked from suggestions" do
    creator = create_actor
    sign_in_as :member
    visit new_work_path

    fill_in "作品名", with: "灯台守の手紙"
    within_fieldset "クレジット" do
      fill_in "表現者・名義", with: "みなせ"
      find(".picker__option", text: "水瀬 はな").click
      assert_field "表現者・名義", with: "水瀬 はな"
      assert_no_selector ".picker__option"
      fill_in "役割", with: "主演"
    end
    click_button "登録する"

    assert_selector ".credit-list", text: "水瀬 はな"
    credit = Work.last.credits.sole
    assert_equal [ creator, "水瀬 はな", "主演" ], [ credit.creator, credit.name.name, credit.role ]
  end

  test "searching while typing" do
    create_work("灯台守の手紙", "2013", create_actor)
    create_work("夜明けの駅", "2025")
    sign_in_as :member
    assert_text "夜明けの駅"

    fill_in "q", with: "水瀬 灯台"
    assert_no_text "夜明けの駅"
    assert_text "灯台守の手紙"
    assert_field "q", with: "水瀬 灯台"
  end

  test "signing in on another device with a QR code" do
    sign_in_as :member
    visit profile_path
    click_button "QRコードを表示"
    assert_selector "svg.qr-code__image"
    url = find("input[value*='transfers']").value

    using_session "phone" do
      visit url
      assert_text "メンバーさんとして"
      click_button "ログイン"
      assert_link "ごみ箱"

      visit url
      assert_text "使用済みか、期限が切れています"
    end
  end
end
