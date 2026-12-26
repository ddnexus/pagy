# frozen_string_literal: true

source 'https://rubygems.org'

gemspec path: './gem'

gem 'rake'

group :development, :test do
  gem 'activesupport'
  gem 'childprocess'
  gem 'debug'
  gem 'ferrum'
  gem 'http' # used by the scripts/contributor-list.rb
  gem 'i18n'
  gem 'irb'
  gem 'minitest'
  gem 'minitest-holdify'
  gem 'minitest-mock'
  gem 'minitest-reporters'
  gem 'oj', require: false # false is for testing with or without it
  gem 'rack'
  gem 'rails-active_search'
  gem 'rails-i18n'
  gem 'rubocop'
  gem 'rubocop-minitest'
  gem 'rubocop-packaging'
  gem 'rubocop-performance'
  gem 'rubocop-rake'
  gem 'rubocop-thread_safety'
  gem 'simplecov', '< 1.4', require: false # 1.4 requires ruby 3.4: remove the limit when pagy drops ruby 3.3
  gem 'thor'
end

group :playground do
  gem 'groupdate'
  gem 'puma'
  gem 'rackup'
  gem 'rails', '~> 8.0'
  gem 'rouge'
  gem 'sequel'
  gem 'sinatra'
  gem 'sqlite3'
end

group :performance do
  # gem 'benchmark-ips'
  # gem 'kalibera'
  # gem 'memory_profiler'
end
