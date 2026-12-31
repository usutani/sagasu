# Anyone can restore. Only an admin can delete for good, and never through an access token.
class Trash::RecordsController < ApplicationController
  before_action :require_admin, only: :destroy
  before_action { @record = model.trashed.find(params[:id]) }

  def update
    @record.restore
    redirect_to @record, notice: "ごみ箱から元に戻しました", status: :see_other
  end

  def destroy
    @record.destroy!
    redirect_to trash_path, notice: "完全に削除しました", status: :see_other
  end
end
