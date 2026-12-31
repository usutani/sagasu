# 名義: a name the creator goes or went by.
class Creator::Name < ApplicationRecord
  include DateRanged

  belongs_to :creator, inverse_of: :names
  has_many :credits, dependent: :nullify

  normalizes :name, with: -> { _1.gsub(/[[:space:]]+/, " ").strip.presence }
  normalizes :reading, with: -> { Searchable.hiragana(_1.unicode_normalize(:nfkc)).squish.presence }

  validates :name, presence: true
end
