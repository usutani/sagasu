class SessionsController < ApplicationController
  allow_unauthenticated_access only: %i[ new create ]
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { redirect_to new_session_path, alert: "しばらく待ってから、もう一度お試しください" }

  def new
    redirect_to first_run_path if User.none?
  end

  def create
    if user = User.authenticate_by(params.permit(:email_address, :password))
      start_session_for user
    else
      redirect_to new_session_path, alert: "メールアドレスかパスワードが違います"
    end
  end

  def destroy
    end_session
    redirect_to new_session_path, status: :see_other
  end
end
