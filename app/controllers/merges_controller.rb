# People only: a merge can't be undone by restoring the duplicate, so access tokens aren't allowed.
class MergesController < ApplicationController
  before_action :set_record
  before_action :set_other

  def new
  end

  def create
    if @other
      @record.absorb @other
      redirect_to @record, notice: "1つにまとめました。内容を確認してください"
    else
      redirect_to [ :new, @record, :merge ], alert: "まとめる相手を選んでください"
    end
  end

  private
    def set_record
      @record = model.kept.find(params[:"#{model.model_name.singular}_id"])
    end

    def set_other
      @other = candidates.find_by(id: params[:other_id]) if params[:other_id].present?
    end

    def candidates
      model.kept.where.not(id: @record.id)
    end
end
