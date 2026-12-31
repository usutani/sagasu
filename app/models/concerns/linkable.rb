module Linkable
  extend ActiveSupport::Concern

  included do
    has_many :links, -> { order(:id) }, as: :linkable, dependent: :destroy, inverse_of: :linkable
    accepts_nested_attributes_for :links, allow_destroy: true, reject_if: :all_blank
  end
end
