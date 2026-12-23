# frozen_string_literal: true

# Run using bin/ci. Every gate runs, so one failure doesn't hide the next.
CI.run do
  step "Setup", "bin/setup --skip-server"

  step "Style: Ruby", "bin/rubocop"
  step "Style: ERB", "bundle exec erb_lint --lint-all"
  step "Security: Gem audit", "bin/bundler-audit"
  step "Security: Importmap vulnerability audit", "bin/importmap audit"
  step "Security: Brakeman code analysis", "bin/brakeman --quiet --no-pager --exit-on-warn --exit-on-error"

  # Views may use classes the last build in app/assets/builds doesn't have; system specs need them styled.
  step "Build: Tailwind", "bin/rails tailwindcss:build"
  step "Tests: RSpec (100% coverage)", "env COVERAGE=true bin/rspec"
end
