class Account < ApplicationRecord
  before_create :generate_join_code

  def self.set_up(user_attributes)
    user = User.new(user_attributes.to_h.merge(role: "admin"))

    transaction do
      create! if user.valid?
      user.save || raise(ActiveRecord::Rollback)
    end

    user
  end

  def reset_join_code
    generate_join_code
    save!
  end

  private
    def generate_join_code
      self.join_code = SecureRandom.base58(16)
    end
end
