class ProfilesController < ApplicationController
  before_action { @user = Current.user }

  def show
  end

  def update
    # A signed-in browser left open shouldn't be enough to take over the account.
    if @user.authenticate(params[:current_password].to_s)
      if @user.update(profile_params)
        @user.sessions.where.not(id: Current.session).destroy_all if @user.saved_change_to_password_digest?
        redirect_to profile_path, notice: "プロフィールを更新しました"
      else
        render :show, status: :unprocessable_entity
      end
    else
      redirect_to profile_path, alert: "現在のパスワードが違います"
    end
  end

  private
    def profile_params
      params.expect(user: [ :name, :email_address, :password ]).compact_blank
    end
end
