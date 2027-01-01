class User < ApplicationRecord
  include Transferable

  ROLES = %w[ member admin ]

  has_secure_password

  has_many :sessions, dependent: :destroy
  has_many :access_tokens, dependent: :destroy
  has_many :edited_creators, class_name: "Creator", foreign_key: :editor_id, dependent: :nullify
  has_many :edited_works, class_name: "Work", foreign_key: :editor_id, dependent: :nullify

  normalizes :email_address, with: -> { _1.strip.downcase }

  validates :name, presence: true
  validates :email_address, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP, allow_blank: true }
  validates :password, length: { minimum: 8 }, allow_nil: true
  validates :role, inclusion: { in: ROLES }

  def admin?
    role == "admin"
  end
end
