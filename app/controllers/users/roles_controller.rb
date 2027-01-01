# Admins can't change their own role, so there's always one left.
class Users::RolesController < ApplicationController
  before_action :require_admin

  def update
    user = User.where.not(id: Current.user.id).find(params[:user_id])
    user.update!(role: params.expect(:role).presence_in(User::ROLES) || raise(ActionController::BadRequest))
    redirect_to users_path, notice: "#{user.name}さんを#{t(user.role, scope: "user.roles")}にしました", status: :see_other
  end
end
