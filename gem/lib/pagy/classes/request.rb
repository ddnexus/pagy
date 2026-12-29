# frozen_string_literal: true

class Pagy
  # Decouple the request from the env, allowing non-rack apps to use pagy by passing a hash.
  # Resolve the :page and :limit options from params.
  class Request
    MAX_INTEGER_LENGTH = ((2**63) - 1).to_s.length # digits of the largest 64-bit integer: longer params cost CPU and memory

    # Parse a client integer param, or return nil when it is too long to be valid.
    # The limit is on the significant digits: a sign or leading zeros do not make
    # a small value too long (e.g. a zero-padded page param), and stripping them
    # keeps the conversion itself bounded to MAX_INTEGER_LENGTH digits.
    def self.integer(value)
      value  = value.to_s.sub(/\A([+-]?)0+(?=\d)/, '\1')
      digits = value.start_with?('+', '-') ? value.length - 1 : value.length
      value.to_i if digits <= MAX_INTEGER_LENGTH
    end

    def initialize(options)
      @options = options
      request  = @options[:request]
      @base_url, @path, @params, @cookie =
        if request.is_a?(Hash)
          request.values_at(:base_url, :path, :params, :cookie)
        else
          [request.base_url, request.path, get_params(request), request.cookies['pagy']]
        end
      # The client may send a non-Hash root_key param (e.g. ?page=2 with the jsonapi root_key 'page'): drop it
      root_key = @options[:root_key]
      @params  = @params.except(root_key).freeze if @params.key?(root_key) && !@params[root_key].is_a?(Hash)
      freeze
    end

    attr_reader :base_url, :path, :params, :cookie

    def resolve_page(page_key = @options[:page_key] || DEFAULT[:page_key], force_integer: true)
      page = @params.dig(@options[:root_key], page_key) || @params[page_key]
      return [Request.integer(page).to_i, 1].max if force_integer

      page if page.is_a?(String) && !page.empty?
    end

    def resolve_limit
      default      = @options[:limit] || DEFAULT[:limit]
      client_limit = @options[:client_limit]
      return default unless client_limit

      limit_key = @options[:limit_key] || DEFAULT[:limit_key]
      limit     = Request.integer(@params.dig(@options[:root_key], limit_key) || @params[limit_key]).to_i
      limit.positive? ? [limit, client_limit].min : default
    end

    private

    # Overriding support
    def get_params(request)
      request.GET.merge(request.POST).to_h.freeze
    end

    prepend Deprecated::Request if defined?(Deprecated::Request)
  end
end
