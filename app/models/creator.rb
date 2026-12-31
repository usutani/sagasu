# 表現者: a person or a group that makes or performs works.
class Creator < ApplicationRecord
  include Editable, Linkable, Searchable, Trashable

  KINDS = %w[ person group ]

  has_many :names, -> { order(Arel.sql("started_on IS NOT NULL, started_on, id")) }, dependent: :destroy, inverse_of: :creator
  has_many :periods, -> { order(:started_on, :id) }, dependent: :destroy, inverse_of: :creator
  has_many :memberships, -> { order(Arel.sql("started_on IS NOT NULL, started_on, id")) }, foreign_key: :group_id, dependent: :destroy, inverse_of: :group
  has_many :affiliations, -> { order(Arel.sql("started_on IS NOT NULL, started_on, id")) }, class_name: "Creator::Membership", foreign_key: :member_id, dependent: :destroy, inverse_of: :member
  has_many :credits, dependent: :destroy
  has_many :works, -> { distinct }, through: :credits

  accepts_nested_attributes_for :names, :periods, :memberships, allow_destroy: true, reject_if: :all_blank

  normalizes :occupation, with: -> { _1.strip.presence }

  before_validation :cache_current_name

  validates :kind, inclusion: { in: KINDS }
  validates :names, presence: true
  validate :at_least_one_name_kept
  validate :only_groups_have_members, :no_repeated_memberships

  scope :alphabetically, -> { order(Arel.sql("COALESCE(creators.reading, creators.name), creators.id")) }

  def current_name
    kept_names.max_by { |name| [ name.ended_on ? 0 : 1, name.ended_on.to_s, name.started_on.to_s ] }
  end

  def former_names
    names.to_a - [ current_name ]
  end

  # The name in use at the time. The most recently adopted one wins where several overlap.
  def name_on(date)
    in_use = names.select { |name| name.cover?(date) } if date
    in_use&.max_by { |name| name.started_on.to_s } || current_name
  end

  # Whatever sits in the trash stays out of sight.
  def listed_memberships
    memberships.reject { |membership| membership.member&.trashed? }
  end

  def listed_affiliations
    affiliations.reject { |affiliation| affiliation.group.trashed? }
  end

  def chronicle(order: nil)
    Chronicle.new(self, order: order)
  end

  private
    def kept_names
      names.reject(&:marked_for_destruction?)
    end

    # Listings sort and page by name in SQL.
    def cache_current_name
      self.name = current_name&.name
      self.reading = current_name&.reading
    end

    def at_least_one_name_kept
      errors.add :names, :blank if names.any? && kept_names.none?
    end

    def kept_memberships
      memberships.reject(&:marked_for_destruction?)
    end

    def only_groups_have_members
      errors.add :memberships, :only_for_groups if kind != "group" && kept_memberships.any?
    end

    def no_repeated_memberships
      if kept_memberships.uniq { |membership| [ membership.member_id, membership.started_on ] }.size < kept_memberships.size
        errors.add :memberships, :taken
      end
    end

    def searchable_words
      kept_names.flat_map { |name| [ name.name, name.reading ] } << occupation
    end
end
