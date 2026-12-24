# frozen_string_literal: true

require "active_support/core_ext/integer/time"

Rails.application.configure do
  # Settings specified here will take precedence over those in config/application.rb.

  # Code is not reloaded between requests.
  config.enable_reloading = false

  # Eager load code on boot for better performance and memory savings (ignored by Rake tasks).
  config.eager_load = true

  # Full error reports are disabled.
  config.consider_all_requests_local = false

  # Turn on fragment caching in view templates.
  config.action_controller.perform_caching = true

  # Cache assets for far-future expiry since they are all digest stamped.
  config.public_file_server.headers = { "cache-control" => "public, max-age=#{1.year.to_i}" }

  # Enable serving of images, stylesheets, and JavaScripts from an asset server.
  # config.asset_host = "http://assets.example.com"

  # Served over plain HTTP on the owner's machine or private network. Behind a proxy with HTTPS, Rails follows the
  # X-Forwarded-Proto header it sends.
  config.assume_ssl = false
  config.force_ssl = false

  # Each installation makes its own secret the first time it starts, and keeps it beside the database.
  unless ENV["SECRET_KEY_BASE_DUMMY"]
    secret = Rails.root.join("storage/secret_key_base")
    secret.write(SecureRandom.hex(64), perm: 0o600) unless secret.exist?
    config.secret_key_base = secret.read
  end

  # Log to STDOUT with the current request id as a default log tag.
  config.log_tags = [:request_id]
  config.logger   = ActiveSupport::TaggedLogging.logger(STDOUT)

  # Change to "debug" to log everything (including potentially personally-identifiable information!).
  config.log_level = ENV.fetch("RAILS_LOG_LEVEL", "info")

  # Don't log any deprecations.
  config.active_support.report_deprecations = false

  # Replace the default in-process memory cache store with a durable alternative.
  # config.cache_store = :mem_cache_store

  # Runs inside Puma: see config/puma.rb and config/recurring.yml.
  config.active_job.queue_adapter = :solid_queue
  config.solid_queue.connects_to = { database: { writing: :queue } }

  # Enable locale fallbacks for I18n (makes lookups for any locale fall back to
  # the I18n.default_locale when a translation cannot be found).
  config.i18n.fallbacks = true

  # Do not dump schema after migrations.
  config.active_record.dump_schema_after_migration = false

  # Only use :id for inspections in production.
  config.active_record.attributes_for_inspect = [:id]

  # Without a login, this is what keeps other sites open in the browser from reading the portfolio. Any IP address is
  # fine; a name has to be said in GROOT_HOSTS, separated by commas.
  config.hosts = ["localhost", IPAddr.new("0.0.0.0/0"), IPAddr.new("::/0"), *ENV.fetch("GROOT_HOSTS", "").split(",").map(&:strip)]
end
