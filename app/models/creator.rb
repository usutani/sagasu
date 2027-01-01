# 表現者: a person or a group that makes or performs works.
class Creator < ApplicationRecord
  include Editable, Linkable, Mergeable, Searchable, Trashable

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

  # Possibly the same creator, registered twice. Namesakes do exist.
  def similar
    self.class.kept.where.not(id: id).where(kind: kind).with_word(kept_names.flat_map { |name| [ name.name, name.reading ] })
      .alphabetically.limit(10).includes(:names, :periods, :links, :editor, memberships: :member, affiliations: :group).to_a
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

    def fill_in_from(other)
      self.occupation ||= other.occupation
    end

    def take_ties_of(other)
      name_ids = other.names.to_h { |name| [ name.id, take_name(name).id ] }

      other.credits.each { |credit| take_credit credit, name_ids[credit.name_id] }
      other.memberships.each { |membership| take_membership memberships, membership, :member_id, group: self }
      other.affiliations.each { |affiliation| take_membership affiliations, affiliation, :group_id, member: self }
      other.periods.each { |period| periods.create!(period.slice(:started_on, :ended_on, :ending, :note)) } if periods.none?
    end

    # The duplicate keeps its own names, so that it still makes sense in the trash.
    def take_name(name)
      own = names.detect { |candidate| Searchable.fold(candidate.name) == Searchable.fold(name.name) }
      return names.create!(name.slice(:name, :reading, :started_on, :ended_on, :note)) unless own

      own.reading ||= name.reading
      own.note = own.note.presence || name.note
      own.assign_attributes(name.slice(:started_on, :ended_on)) unless own.started_on || own.ended_on
      own.save!
      own
    end

    def take_credit(credit, name_id)
      same_work = Credit.where(creator_id: id, work_id: credit.work_id).order(:id)

      if own = same_work.find_by(role: credit.role) || (same_work.first if credit.role.nil?)
        own.update!(name_id: own.name_id || name_id)
        credit.destroy!
      else
        credit.update!(creator_id: id, name_id: name_id)
      end
    end

    def take_membership(own, membership, counterpart, change)
      if membership[counterpart] == id
        membership.destroy!
      elsif same = own.find_by(counterpart => membership[counterpart], started_on: membership.started_on)
        same.update!(ended_on: same.ended_on || membership.ended_on, role: same.role || membership.role)
        membership.destroy!
      else
        membership.update!(change)
      end
    end

    def searchable_words
      kept_names.flat_map { |name| [ name.name, name.reading ] } << occupation
    end
end
