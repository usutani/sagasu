# Suggestions for picking who is credited, and under which name.
class NamesController < ApplicationController
  def index
    creators = params[:q].present? ? Creator.matching(params[:q]).alphabetically.limit(10).includes(:names) : []
    render partial: "names/suggestions", locals: { creators: creators }
  end
end
