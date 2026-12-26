# frozen_string_literal: true

# ################# IMPORTANT WARNING #################
# This setup forces Pagy to use the Rails `url_for` method,
# which is significantly slower (~20x) than Pagy's native URL generation.

# Use this file ONLY if you absolutely want to support the page param as a dynamic segment.
# (e.g. get '/comments(/:page)', to: 'comments#index').
# #####################################################

# USAGE

# initializers/pagy.rb
# require Pagy::ROOT.join('apps/enable_rails_page_segment.rb')

# config/routes.rb (example)
# get '/comments(/:page)', to: 'comments#index'

# Require the pagy sources to override
require_relative '../lib/pagy/toolbox/paginators/method'
require_relative '../lib/pagy/modules/abilities/linkable'

class Pagy
  # Use plain Strings tokens instead of Pagy::EscapedValue strings
  remove_const(:PAGE_TOKEN)
  PAGE_TOKEN = '___PAGY_PAGE___'

  remove_const(:LIMIT_TOKEN)
  LIMIT_TOKEN = '___PAGY_LIMIT___'

  # Switch to the `request.params` to get access to rails-added path parameters.
  # Convert them to a plain Hash, so that the nested root_key hash that pagy fills is the one it reads back.
  module RequestOverride
    def get_params(request)
      request.params.to_hash.freeze
    end
  end
  Request.prepend RequestOverride

  # Inject the caller context into the Pagy instance
  module MethodOverride
    def pagy(...)
      super.tap { it[0].instance_variable_set(:@context, self) }
    end
  end
  Method.prepend MethodOverride

  # Compose the final URL using `url_for`.
  # Only the route path parameters and the pagy page and limit keys go at the top level of the `url_for` options.
  # Every other param goes under its :params key, which Rails appends to the query string and never reads as an
  # option, so that a client param such as `script_name`, `host` or `use_route` cannot alter the generated URLs.
  module LinkableOverride
    def compose_url(absolute, _path, params, fragment)
      route_keys   = [*@context.request.path_parameters.keys, @options[:page_key], @options[:limit_key]].map(&:to_s)
      route, query = params.to_h.partition { |key, _| route_keys.include?(key.to_s) }.map(&:to_h)
      route[:params]    = query
      route[:anchor]    = fragment.delete_prefix('#') unless fragment.to_s.empty?
      route[:only_path] = !absolute
      @context.url_for(route)
    end
  end
  Linkable.prepend LinkableOverride
end
