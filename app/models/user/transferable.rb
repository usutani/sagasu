# Links that sign someone in on another device, without typing the password there.
module User::Transferable
  extend ActiveSupport::Concern

  included do
    # Changing the password or using any link ends all the links made before.
    generates_token_for(:transfer, expires_in: 10.minutes) { [ password_salt.last(10), transfers_count ] }
  end

  # True only once per link, even if it's opened twice at the same time.
  def claim_transfer
    self.class.where(id: id, transfers_count: transfers_count).update_all("transfers_count = transfers_count + 1") == 1
  end
end
