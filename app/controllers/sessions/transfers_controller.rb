class Sessions::TransfersController < ApplicationController
  allow_unauthenticated_access only: %i[ show update ]
  before_action :set_user, only: %i[ show update ]

  def create
    flash[:transfer_url] = session_transfer_url(Current.user.generate_token_for(:transfer))
    redirect_to profile_path(anchor: "transfer")
  end

  # Only asks, so that link previews don't use the link up.
  def show
  end

  def update
    if @user.claim_transfer
      Current.session&.destroy
      start_session_for @user
    else
      refuse
    end
  end

  private
    def set_user
      @user = User.find_by_token_for(:transfer, params[:token])
      refuse unless @user
    end

    def refuse
      redirect_to new_session_path, alert: "このリンクは使用済みか、期限が切れています"
    end
end
