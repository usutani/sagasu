# Remembers who touched the record last and, when an AI agent did, through which access token.
module Editable
  extend ActiveSupport::Concern

  included do
    belongs_to :editor, class_name: "User", optional: true

    before_save do
      if Current.user
        self.editor = Current.user
        self.edited_via = Current.access_token&.name
      end
    end
  end
end
