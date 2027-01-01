# frozen_string_literal: true

source "https://rubygems.org"

gem "rails", "~> 8.1.4"
# The modern asset pipeline for Rails [https://github.com/rails/propshaft]
gem "propshaft"
# Use sqlite3 as the database for Active Record
gem "sqlite3", ">= 2.1"
# Use the Puma web server [https://github.com/puma/puma]
gem "puma", ">= 5.0"
# Use JavaScript with ESM import maps [https://github.com/rails/importmap-rails]
gem "importmap-rails"
# Hotwire's SPA-like page accelerator [https://turbo.hotwired.dev]
gem "turbo-rails"
# Hotwire's modest JavaScript framework [https://stimulus.hotwired.dev]
gem "stimulus-rails"
# Use Tailwind CSS [https://github.com/rails/tailwindcss-rails]
gem "tailwindcss-rails"
# Lucide icons, the design system's icon set [https://github.com/heyvito/lucide-rails]
gem "lucide-rails"
# Runs the daily bank update inside Puma, with a database of its own [https://github.com/rails/solid_queue]
gem "solid_queue"
# Guesses the category of what was never seen before; without a key nothing is asked [https://github.com/anthropics/anthropic-sdk-ruby]
gem "anthropic", require: false
# Reads the bills and statements the banks only give in PDF or CSV [https://github.com/yob/pdf-reader]
gem "pdf-reader"
gem "csv"
# Locale data for pt-BR (dates, numbers, validation messages) [https://github.com/svenfuchs/rails-i18n]
gem "rails-i18n", "~> 8.1.2"
# Reduces boot times through caching; required in config/boot.rb
gem "bootsnap", require: false

group :development, :test do
  # See https://guides.rubyonrails.org/debugging_rails_applications.html#debugging-with-the-debug-gem
  gem "debug", platforms: %i[mri windows], require: "debug/prelude"

  # Audits gems for known security defects (use config/bundler-audit.yml to ignore issues)
  gem "bundler-audit", require: false

  # Static analysis for security vulnerabilities [https://brakemanscanner.org/]
  gem "brakeman", require: false

  # Omakase Ruby styling [https://github.com/rails/rubocop-rails-omakase/]
  gem "rubocop-rails-omakase", require: false
  gem "rubocop-rails", require: false
  gem "rubocop-rspec", require: false
  gem "rubocop-factory_bot", require: false

  # Testing [https://rspec.info]
  gem "rspec-rails", "~> 8.1"
  gem "factory_bot_rails"

  # N+1 query detection [https://github.com/flyerhzm/bullet]
  gem "bullet"
end

group :development do
  # Use console on exceptions pages [https://github.com/rails/web-console]
  gem "web-console"

  # ERB linting [https://github.com/Shopify/erb_lint]
  gem "erb_lint", require: false
end

group :test do
  # System tests [https://github.com/teamcapybara/capybara]
  gem "capybara"
  gem "selenium-webdriver"

  gem "shoulda-matchers", "~> 8.0"

  # Code coverage [https://github.com/simplecov-ruby/simplecov]
  gem "simplecov", require: false
  gem "webmock", require: false
end
