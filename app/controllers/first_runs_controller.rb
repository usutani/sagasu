class FirstRunsController < ApplicationController
  allow_unauthenticated_access
  before_action { redirect_to root_path if User.any? }

  def show
    @user = User.new
  end

  def create
    @user = Account.set_up(params.expect(user: [ :name, :email_address, :password ]))

    if @user.persisted?
      start_session_for @user
    else
      render :show, status: :unprocessable_entity
    end
  rescue ActiveRecord::RecordNotUnique
    redirect_to root_path
  end
end
