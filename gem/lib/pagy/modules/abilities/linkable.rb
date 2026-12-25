# frozen_string_literal: true

require 'cgi/escape'
require 'uri'

class Pagy
  # Support spaces in placeholder params
  class EscapedValue < String; end

  # Handle the url and anchor
  module Linkable
    module QueryUtils
      module_function

      # Extracted from Rack::Utils and reformatted for rubocop.
      # Allow unescaped Pagy::RawQueryValue.
      def build_nested_query(value, prefix = nil)
        case value
        when Array
          item_prefix = "#{prefix}[]"
          buffer      = +''
          value.each do |v|
            buffer << '&' unless buffer.empty?
            buffer << build_nested_query(v, item_prefix)
          end
          buffer
        when Hash
          buffer = +''
          value.each do |k, v|
            pair = build_nested_query(v, prefix ? "#{prefix}[#{k}]" : k)
            next if pair.empty?

            buffer << '&' unless buffer.empty?
            buffer << pair
          end
          buffer
        when nil
          escape(prefix)
        else
          raise ArgumentError, 'value must be a Hash' if prefix.nil?

          escaped_value = value.is_a?(EscapedValue) ? value : escape(value)
          "#{escape(prefix)}=#{escaped_value}"
        end
      end

      # CGI.escape is several times faster than URI.encode_www_form_component and returns the same bytes,
      # except for '*' and '~', which are left to URI. URI returns US-ASCII, CGI the input encoding.
      def escape(str)
        str   = str.to_s
        bytes = str.ascii_only? ? str : str.b
        return URI.encode_www_form_component(bytes) if bytes.include?('*') || bytes.include?('~')

        CGI.escape(bytes).force_encoding(Encoding::US_ASCII)
      end
    end

    protected

    # Overriding support for classes with composite page param
    def compose_page_param(page) = page

    # Return the URL for the page, relying on the Pagy::Request
    def compose_page_url(page, **options)
      opts      = options.empty? ? @options : @options.merge(options)
      params    = @request.params.clone(freeze: false)
      root_key  = opts[:root_key]
      container = if root_key
                    params[root_key] = params[root_key]&.clone(freeze: false) || {}
                  else
                    params
                  end

      page_key   = opts[:page_key]
      page_param = compose_page_param(page)
      page_param ? container[page_key] = page_param : container.delete(page_key)

      limit_key = opts[:limit_key]
      opts[:client_limit] && opts[:limit] ? container[limit_key] = opts[:limit] : container.delete(limit_key)

      opts[:querify]&.(params) # Must modify the params: the returned value is ignored
      raw_fragment = opts[:fragment]
      fragment     = if raw_fragment && !raw_fragment.empty?
                       raw_fragment.start_with?('#') ? raw_fragment : "##{raw_fragment}"
                     end

      compose_url(opts[:absolute], opts[:path], params, fragment)
    end

    # Overriding support
    def compose_url(absolute, path, params, fragment)
      query_string = QueryUtils.build_nested_query(params)
      "#{@request.base_url if absolute}#{path || @request.path}#{'?' unless query_string.empty?}#{query_string}#{fragment}"
    end
  end
end
