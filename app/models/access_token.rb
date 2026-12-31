# Lets an AI agent use the JSON API on behalf of a user. Only the digest is stored.
class AccessToken < ApplicationRecord
  PERMISSIONS = %w[ read write delete ] # Each includes the ones before it.

  belongs_to :user

  attr_reader :token

  validates :name, presence: true
  validates :permission, inclusion: { in: PERMISSIONS }

  before_create do
    @token = "sagasu_#{SecureRandom.base58(32)}"
    self.token_digest = self.class.digest(@token)
  end

  def self.authenticate(token)
    find_by(token_digest: digest(token))&.tap { |access_token| access_token.touch(:last_used_at) }
  end

  def self.digest(token)
    OpenSSL::Digest::SHA256.hexdigest(token)
  end

  def allows?(request)
    needed = request.get? || request.head? ? "read" : request.delete? ? "delete" : "write"
    PERMISSIONS.index(permission) >= PERMISSIONS.index(needed)
  end
end
