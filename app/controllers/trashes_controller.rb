class TrashesController < ApplicationController
  def show
    @records = [ Creator, Work ].flat_map { |model| model.trashed.includes(:editor).to_a }.sort_by(&:trashed_at).reverse
  end
end
