require "test_helper"
require "capybara/selenium/driver"

# Between tests, Capybara 3.40 clears the data of origin "*", which Chrome 158 and later refuse.
# Cookies are all that this app keeps in the browser. Remove this once Capybara is fixed:
# https://github.com/teamcapybara/capybara/issues/2865
module ClearCookiesOnly
  private
    def execute_cdp(command, params = {})
      command == "Storage.clearDataForOrigin" ? super("Network.clearBrowserCookies") : super
    end
end
Capybara::Selenium::Driver::ChromeDriver.prepend ClearCookiesOnly

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1200, 1000 ] do |options|
    # Chrome's sandbox refuses to run as root, as in containers.
    options.add_argument("--no-sandbox") if Process.uid.zero?

    # "password" is a leaked password. Chrome's warning takes the focus, and what's typed next, from the page.
    options.add_preference("profile.password_manager_leak_detection", false)
  end

  def sign_in_as(name)
    visit new_session_path
    fill_in "メールアドレス", with: users(name).email_address
    fill_in "パスワード", with: "password"
    click_button "ログイン"
    assert_link "ごみ箱"
  end
end
