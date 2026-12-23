# frozen_string_literal: true

# Coverage must start before the application is loaded.
# The 100% minimum is enforced only on full runs (COVERAGE=true, set by bin/ci),
# so running a single spec file locally does not fail on coverage.
if ENV["COVERAGE"]
  require "simplecov"

  SimpleCov.start "rails" do
    enable_coverage :branch
    cover "{app,lib}/**/*.rb"
    minimum_coverage line: 100, branch: 100
  end
end

require "spec_helper"
ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
abort("The Rails environment is running in production mode!") if Rails.env.production?
require "rspec/rails"

Rails.root.glob("spec/support/**/*.rb").sort_by(&:to_s).each { |f| require f }

begin
  ActiveRecord::Migration.maintain_test_schema!
rescue ActiveRecord::PendingMigrationError => e
  abort e.to_s.strip
end

RSpec.configure do |config|
  config.use_transactional_fixtures = true
  config.infer_spec_type_from_file_location!
  config.filter_rails_from_backtrace!

  config.define_derived_metadata do |meta|
    meta[:aggregate_failures] = true
  end
end
