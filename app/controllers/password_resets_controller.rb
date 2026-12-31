class PasswordResetsController < ApplicationController
  allow_unauthenticated_access
  before_action :set_user

  def show
  end

  def update
    if @user.update(password: params.expect(user: [ :password ])[:password].presence)
      @user.sessions.destroy_all
      redirect_to new_session_path, notice: "パスワードを変更しました。新しいパスワードでログインしてください"
    else
      render :show, status: :unprocessable_entity
    end
  end

  private
    def set_user
      @user = User.find_by_password_reset_token(params[:token])
      redirect_to new_session_path, alert: "このリンクは無効か、期限が切れています" unless @user
    end
end
