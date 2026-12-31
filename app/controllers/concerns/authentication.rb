# People sign in with a session cookie. AI agents send "Authorization: Bearer <access token>",
# which only works in controllers that opt in with allow_access_tokens.
module Authentication
  extend ActiveSupport::Concern

  included do
    # A browser never attaches a bearer token by itself, so there's nothing to forge.
    protect_from_forgery with: :exception, unless: :bearer_request?

    before_action :require_authentication
    helper_method :signed_in?

    class_attribute :access_tokens_allowed, default: false
  end

  class_methods do
    def allow_unauthenticated_access(**options)
      skip_before_action :require_authentication, **options
      before_action :resume_session, **options
    end

    def allow_access_tokens
      self.access_tokens_allowed = true
    end
  end

  private
    def signed_in?
      Current.user.present?
    end

    def require_authentication
      if bearer_request?
        request.format = :json
        authenticate_by_access_token
      else
        resume_session || request_authentication
      end
    end

    def bearer_request?
      request.authorization.to_s.match?(/\ABearer /i)
    end

    def authenticate_by_access_token
      access_token = AccessToken.authenticate(request.authorization.split(" ", 2).last)

      if access_token.nil?
        render_json_error "アクセストークンが無効です", :unauthorized
      elsif !access_tokens_allowed
        render_json_error "この操作はアクセストークンでは行えません", :forbidden
      elsif !access_token.allows?(request)
        render_json_error "このアクセストークンには、この操作の権限がありません", :forbidden
      else
        Current.access_token = access_token
      end
    end

    def resume_session
      Current.session ||= Session.find_by(id: cookies.signed[:session_id]) if cookies.signed[:session_id]
    end

    def request_authentication
      if request.format.json?
        render_json_error "認証が必要です", :unauthorized
      elsif User.none?
        redirect_to first_run_path
      else
        session[:return_to] = request.fullpath if request.get?
        redirect_to new_session_path
      end
    end

    def start_session_for(user)
      return_to = session[:return_to]
      reset_session

      Current.session = user.sessions.create!(user_agent: request.user_agent, ip_address: request.remote_ip)
      cookies.signed.permanent[:session_id] = { value: Current.session.id, httponly: true, same_site: :lax }

      redirect_to return_to || root_path
    end

    def end_session
      Current.session&.destroy
      cookies.delete :session_id
      reset_session
    end

    def require_admin
      head :forbidden unless Current.user.admin?
    end
end
