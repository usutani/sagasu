# There's no outgoing mail, so an admin issues the link and passes it on.
class Users::PasswordResetsController < ApplicationController
  before_action :require_admin

  def create
    user = User.find(params[:user_id])
    flash[:password_reset] = { "name" => user.name, "url" => password_reset_url(user.password_reset_token) }
    redirect_to users_path
  end
end
