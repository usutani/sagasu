require "test_helper"

class AccountsTest < ActionDispatch::IntegrationTest
  test "everything needs signing in, and sign-in returns to the page asked for" do
    get creators_path
    assert_redirected_to new_session_path
    post session_path, params: { email_address: "member@example.com", password: "password" }
    assert_redirected_to creators_path
    delete session_path
    get creators_path
    assert_redirected_to new_session_path
  end

  test "wrong password" do
    post session_path, params: { email_address: "member@example.com", password: "nope" }
    assert_redirected_to new_session_path
  end

  test "first run creates an admin, once" do
    get first_run_path
    assert_redirected_to root_path

    [ Session, AccessToken, User, Account ].each(&:delete_all)
    get root_path
    assert_redirected_to first_run_path
    post first_run_path, params: { user: { name: "一人目", email_address: "one@example.com", password: "short" } }
    assert_response :unprocessable_entity
    assert_equal 0, Account.count
    post first_run_path, params: { user: { name: "一人目", email_address: "one@example.com", password: "password" } }
    assert_redirected_to root_path
    assert User.first.admin?
  end

  test "joining needs the invitation and never makes an admin" do
    get join_path("wrong")
    assert_response :not_found
    post join_path("joincode"), params: { user: { name: "新人", email_address: "new@example.com", password: "password", role: "admin" } }
    assert_redirected_to root_path
    assert_not User.find_by(email_address: "new@example.com").admin?
  end

  test "an admin issues a password reset link that works once" do
    sign_in_as :admin
    post user_password_reset_path(users(:member))
    follow_redirect!
    url = css_select("input[value*='password_resets']").first["value"]
    delete session_path

    get url
    assert_response :success
    patch url, params: { user: { password: "" } }
    assert_response :unprocessable_entity
    patch url, params: { user: { password: "new-password" } }
    assert_redirected_to new_session_path
    assert users(:member).reload.authenticate("new-password")
    get url
    assert_redirected_to new_session_path
  end

  test "members can't manage users" do
    sign_in_as :member
    delete user_path(users(:admin))
    assert_response :forbidden
    post user_password_reset_path(users(:admin))
    assert_response :forbidden
    patch join_code_path
    assert_response :forbidden
  end

  test "deleting a user keeps what they registered" do
    work = Work.create!(title: "a", editor: users(:member))
    sign_in_as :admin
    delete user_path(users(:member))
    assert_nil work.reload.editor
  end

  test "changing the profile needs the current password" do
    sign_in_as :member
    patch profile_path, params: { current_password: "nope", user: { password: "new-password" } }
    assert users(:member).reload.authenticate("password")
    patch profile_path, params: { current_password: "password", user: { name: "改名", password: "" } }
    assert_equal "改名", users(:member).reload.name
    assert users(:member).authenticate("password")
  end

  test "signing in leaves a cookie that scripts and other sites can't use, and signing out ends it for good" do
    sign_in_as :member
    cookie = Array(response.headers["Set-Cookie"]).flat_map(&:lines).grep(/\Asession_id=/).sole
    assert_match(/httponly/i, cookie)
    assert_match(/samesite=lax/i, cookie)

    stolen = cookies[:session_id]
    delete session_path
    cookies[:session_id] = stolen
    get profile_path
    assert_redirected_to new_session_path
  end

  test "joining without the invitation or with a short password fails" do
    assert_no_difference -> { User.count } do
      post join_path("wrong"), params: { user: { name: "新人", email_address: "new@example.com", password: "password" } }
      assert_response :not_found
      post join_path("joincode"), params: { user: { name: "新人", email_address: "new@example.com", password: "1234567" } }
      assert_response :unprocessable_entity
    end
  end

  test "a new password signs out everywhere else" do
    other_device = open_session
    other_device.post session_path, params: { email_address: "member@example.com", password: "password" }
    sign_in_as :member

    patch profile_path, params: { current_password: "password", user: { password: "new-password" } }
    get profile_path
    assert_response :success
    other_device.get profile_path
    other_device.assert_redirected_to new_session_path

    open_session.patch password_reset_path(users(:member).reload.password_reset_token), params: { user: { password: "newer-password" } }
    get profile_path
    assert_redirected_to new_session_path
  end

  test "admins can't delete themselves, nor anyone another's access token" do
    sign_in_as :admin
    delete user_path(users(:admin))
    assert_response :not_found
    delete access_token_path(access_tokens(:writer))
    assert_response :not_found
    assert AccessToken.exists?(access_tokens(:writer).id)
  end

  test "a new access token is shown once" do
    sign_in_as :member
    post access_tokens_path, params: { access_token: { name: "Agent", permission: "write" } }
    follow_redirect!
    token = css_select("input[value^='sagasu_']").first["value"]
    assert_equal "Agent", AccessToken.authenticate(token).name
    assert AccessToken.find_by(name: "Agent").last_used_at
    get profile_path
    assert_select "input[value^='sagasu_']", 0
  end

  test "admins change the role of others, but not their own" do
    admin, member = users(:admin), users(:member)
    sign_in_as :admin

    get users_path
    assert_select "form[action=?]", user_role_path(member)
    assert_select "form[action=?]", user_role_path(admin), count: 0

    patch user_role_path(member), params: { role: "admin" }
    assert_redirected_to users_path
    assert member.reload.admin?

    patch user_role_path(member), params: { role: "member" }
    assert_not member.reload.admin?

    patch user_role_path(member), params: { role: "owner" }
    assert_response :bad_request
    patch user_role_path(admin), params: { role: "member" }
    assert_response :not_found
    assert admin.reload.admin?
  end

  test "neither members nor tokens change roles" do
    patch user_role_path(users(:member)), headers: bearer("delete-token"), params: { role: "admin" }, as: :json
    assert_response :forbidden

    sign_in_as :member
    get users_path
    assert_select "form[action$='/role']", count: 0
    patch user_role_path(users(:member)), params: { role: "admin" }
    assert_response :forbidden
    assert_not users(:member).reload.admin?
  end

  test "a QR code signs in on another device, once" do
    url = transfer_url_for(:member)
    other_device = open_session

    other_device.get url
    other_device.assert_response :success
    other_device.assert_select "p", /メンバーさんとして/
    other_device.get profile_path
    other_device.assert_redirected_to new_session_path

    other_device.patch url
    other_device.follow_redirect! while other_device.response.redirect?
    other_device.get profile_path
    other_device.assert_response :success

    another_device = open_session
    [ :get, :patch ].each do |verb|
      another_device.public_send verb, url
      another_device.assert_redirected_to new_session_path
    end
    get profile_path
    assert_response :success
  end

  test "a QR code stops working after ten minutes or a new password" do
    url = transfer_url_for(:member)
    travel 11.minutes do
      open_session.tap { |device| device.patch url }.assert_redirected_to new_session_path
    end

    url = transfer_url_for(:member)
    users(:member).update!(password: "new-password")
    open_session.tap { |device| device.patch url }.assert_redirected_to new_session_path
  end

  test "a link opened twice at the same time works once" do
    first, second = 2.times.map { User.find(users(:member).id) }
    assert first.claim_transfer
    assert_not second.claim_transfer
  end

  test "access tokens can't make a QR code" do
    post session_transfers_path, headers: bearer("delete-token"), as: :json
    assert_response :forbidden
  end

  test "email addresses are checked, unique and not case-sensitive" do
    assert_not User.new(name: "a", password: "password", email_address: "a").valid?
    assert_not User.new(name: "a", password: "password", email_address: " MEMBER@example.com ").valid?
    post session_path, params: { email_address: " Member@Example.com ", password: "password" }
    assert_redirected_to root_path
  end

  test "a new invitation replaces the old one" do
    sign_in_as :admin
    patch join_code_path
    assert_redirected_to users_path
    delete session_path
    get join_path("joincode")
    assert_response :not_found
    get join_path(Account.first.join_code)
    assert_response :success
  end

  test "signing in before the first run leads there" do
    [ Session, AccessToken, User, Account ].each(&:delete_all)
    get new_session_path
    assert_redirected_to first_run_path
  end

  test "deleting a user keeps the creators they registered" do
    creator = Creator.create!(names_attributes: [ { name: "a" } ], editor: users(:member))
    sign_in_as :admin
    delete user_path(users(:member))
    assert_nil creator.reload.editor
  end

  private
    def transfer_url_for(name)
      sign_in_as name
      post session_transfers_path
      follow_redirect!
      assert_select "svg.qr-code__image"
      css_select("input[value*='transfers']").first["value"]
    end
end
