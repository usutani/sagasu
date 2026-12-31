class Current < ActiveSupport::CurrentAttributes
  attribute :session, :access_token

  def user
    (session || access_token)&.user
  end
end
