class UsersController < ApplicationController
  allow_unauthenticated_access only: %i[ new create ]
  before_action :require_admin, only: :destroy
  before_action :verify_join_code, only: %i[ new create ]
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { head :too_many_requests }

  def index
    @users = User.order(:name)
    @account = Account.first!
  end

  def new
    @user = User.new
  end

  def create
    @user = User.new(params.expect(user: [ :name, :email_address, :password ]))

    if @user.save
      start_session_for @user
    else
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    User.where.not(id: Current.user.id).find(params[:id]).destroy!
    redirect_to users_path, notice: "ユーザーを削除しました", status: :see_other
  end

  private
    def verify_join_code
      head :not_found unless Account.exists?(join_code: params[:join_code])
    end
end
