class Link < ApplicationRecord
  belongs_to :linkable, polymorphic: true, touch: true

  normalizes :url, :label, with: -> { _1.strip.presence }

  validates :url, presence: true
  validate :url_on_the_web, if: :url?

  def title
    label.presence || URI.parse(url).host
  end

  private
    # Links are rendered as hrefs, so javascript: and the like must not get in.
    def url_on_the_web
      uri = URI.parse(url)
      errors.add :url, :invalid unless uri.is_a?(URI::HTTP) && uri.host.present?
    rescue URI::InvalidURIError
      errors.add :url, :invalid
    end
end
