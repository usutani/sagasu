class ApplicationController < ActionController::Base
  include Authentication, StrictParameters

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  rescue_from ActiveRecord::RecordNotFound do |error|
    request.format.json? ? render_json_error("見つかりません", :not_found) : raise(error)
  end

  rescue_from ActionController::ParameterMissing do |error|
    request.format.json? ? render_json_error(error.message, :bad_request) : raise(error)
  end

  private
    def render_json_error(message, status)
      render json: { errors: Array(message) }, status: status
    end
end
