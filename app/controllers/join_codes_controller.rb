class JoinCodesController < ApplicationController
  before_action :require_admin

  def update
    Account.first!.reset_join_code
    redirect_to users_path, notice: "招待リンクを作り直しました", status: :see_other
  end
end
