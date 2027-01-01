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

  test "a new access token is shown once" do
    sign_in_as :member
    post access_tokens_path, params: { access_token: { name: "Agent", permission: "write" } }
    follow_redirect!
    token = css_select("input[value^='sagasu_']").first["value"]
    assert_equal "Agent", AccessToken.authenticate(token).name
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
end
