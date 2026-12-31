# Tells API clients about keys it doesn't know, rather than dropping them and reporting success.
module StrictParameters
  extend ActiveSupport::Concern

  class UnknownKeys < StandardError
    def initialize(keys)
      super "知らない項目があります: #{keys.join(", ")}"
    end
  end

  included do
    wrap_parameters false
    rescue_from(UnknownKeys) { |error| render_json_error(error.message, :bad_request) }
  end

  class_methods do
    def allow_query(*keys, **options)
      before_action(**options) { reject_unknown request.query_parameters.keys - keys.map(&:to_s) }
    end
  end

  private
    def expect_strictly(root, filters, besides: [])
      params.expect(root => filters).tap do |permitted|
        reject_unknown (request.request_parameters.keys - [ root, *besides ].map(&:to_s)) + unknown_keys(params[root], permitted, root.to_s)
      end
    rescue ActionController::ParameterMissing
      # Also raised when nothing sent was usable, in which case the keys say more.
      reject_unknown params[root].keys.map { |key| "#{root}.#{key}" } if params[root].is_a?(ActionController::Parameters)
      raise
    end

    def reject_unknown(keys)
      raise UnknownKeys.new(keys) if request.format.json? && keys.any?
    end

    def unknown_keys(given, permitted, path)
      case given
      when ActionController::Parameters
        given.keys.flat_map do |key|
          permitted.key?(key) ? unknown_keys(given[key], permitted[key], "#{path}.#{key}") : "#{path}.#{key}"
        end
      when Array
        return [ path ] unless permitted.is_a?(Array) && permitted.size == given.size
        given.zip(permitted).flat_map.with_index { |(item, allowed), index| unknown_keys(item, allowed, "#{path}[#{index}]") }
      else
        []
      end
    end
end
