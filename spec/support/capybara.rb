# frozen_string_literal: true

# Icon-only controls and the wallet's fields are named by aria-label, so Capybara has to look there to find them.
Capybara.enable_aria_label = true

# Between examples Capybara 3.40 clears cookies and local storage for the origin "*", which Chrome 158 refuses as
# not a URL, failing every system spec. Cookies go for every site and local storage for the app's server instead.
module ClearStorageOfTheServer
  private

  def execute_cdp(cmd, params = {})
    return super unless cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"

    super("Network.clearBrowserCookies")
    origin = Capybara.current_session.server&.base_url
    return unless origin && params[:storageTypes].include?("local_storage")

    super(cmd, params.merge(origin:, storageTypes: "local_storage"))
  end
end

require "capybara/selenium/driver"
Capybara::Selenium::Driver::ChromeDriver.prepend(ClearStorageOfTheServer)

# System specs run in headless Chromium by default. Set HEADLESS=false to watch the browser.
RSpec.configure do |config|
  config.before(:each, type: :system) do
    driven_by :selenium, using: (ENV["HEADLESS"] == "false" ? :chrome : :headless_chrome), screen_size: [1400, 1400]
  end
end
