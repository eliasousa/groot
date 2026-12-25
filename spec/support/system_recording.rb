# frozen_string_literal: true

# Records system specs as step-by-step GIFs to attach to pull requests.
#
#   bin/record_gifs spec/system/goals_spec.rb             # both viewports
#   RECORD_GIF=mobile bin/rspec spec/system/goals_spec.rb  # one viewport (mobile | desktop)
#
# Each example is written to tmp/recordings/<example>_<viewport>.gif. A Selenium event listener saves
# a frame whenever the page is about to change (before each visit, click and typed field), after each
# visit and once more when the example ends; ffmpeg turns the frames into a GIF that shows each step
# for FRAME_SECONDS. Off by default so regular runs stay fast. An example about what only a phone has is
# tagged :phone, and isn't recorded on desktop.
module SystemRecording
  DIR = Rails.root.join("tmp/recordings")
  FRAME_SECONDS = 1.0
  VIEWPORTS = {
    "mobile" => { width: 390, height: 844, mobile: true, gif_width: 390 },
    "desktop" => { width: 1280, height: 800, mobile: false, gif_width: 1024 }
  }.freeze

  class Listener < Selenium::WebDriver::Support::AbstractEventListener
    attr_accessor :frames_dir

    def before_navigate_to(_url, driver) = capture(driver)

    def after_navigate_to(_url, driver) = capture(driver)

    def before_click(_element, driver) = capture(driver)

    def before_change_value_of(_element, driver) = capture(driver)

    def capture(driver)
      return if frames_dir.nil? || driver.current_url.start_with?("data:", "about:")

      frames = frames_dir.children.sort
      path = frames_dir.join(format("%04d.png", frames.size))
      driver.save_screenshot(path.to_s)
      path.delete if frames.any? && FileUtils.identical?(frames.last, path) # nothing changed on screen
    end
  end

  class << self
    def viewport_name
      ENV.fetch("RECORD_GIF", nil)
    end

    def viewport
      VIEWPORTS.fetch(viewport_name) do
        abort "RECORD_GIF must be one of #{VIEWPORTS.keys.join(', ')} (got #{viewport_name.inspect})"
      end
    end

    def enabled?
      viewport_name.present?
    end

    def listener
      @listener ||= Listener.new
    end

    def start(example)
      listener.frames_dir = Pathname(Dir.mktmpdir("frames"))
      @gif = DIR.join("#{example.full_description.parameterize(separator: '_')}_#{viewport_name}.gif")
    end

    def finish(driver)
      listener.capture(driver)
      frames_dir = listener.frames_dir
      listener.frames_dir = nil
      encode(frames_dir)
    ensure
      FileUtils.rm_rf(frames_dir) if frames_dir
    end

    private

    def encode(frames_dir)
      frames = frames_dir.children.sort
      return if frames.empty?

      FileUtils.cp(frames.last, frames_dir.join(format("%04d.png", frames.size))) # hold the final screen
      FileUtils.mkdir_p(DIR)
      filters = "scale=#{viewport[:gif_width]}:-1:flags=lanczos,split[a][b];[a]palettegen[p];[b][p]paletteuse"
      system("ffmpeg", "-loglevel", "error", "-y", "-framerate", (1 / FRAME_SECONDS).to_s,
             "-i", frames_dir.join("%04d.png").to_s, "-vf", filters, "-loop", "0", @gif.to_s,
             exception: true)
      RSpec.configuration.reporter.message("Recorded #{@gif.relative_path_from(Rails.root)}")
    end
  end
end

if SystemRecording.enabled?
  # Among three or more candidates Capybara filters by text in a script, and an element that comes back
  # from a script skips the listener: a click inside within("tr", text: ...) would leave no frame.
  ENV["DISABLE_CAPYBARA_SELENIUM_OPTIMIZATIONS"] = "true"

  RSpec.configure do |config|
    config.filter_run_excluding(:phone) if SystemRecording.viewport_name == "desktop"

    # Runs after spec/support/capybara.rb, so this driver wins.
    config.before(:each, type: :system) do |example|
      viewport = SystemRecording.viewport
      driven_by :selenium, using: :headless_chrome, screen_size: [1400, 1400],
                           options: {
                             name: :"recording_#{SystemRecording.viewport_name}",
                             listener: SystemRecording.listener
                           } do |options|
        options.add_argument("--no-sandbox")
        options.add_argument("--disable-dev-shm-usage")
        options.add_emulation(device_metrics: { **viewport.slice(:width, :height, :mobile), pixelRatio: 1 })
      end
      SystemRecording.start(example)
    end

    config.after(:each, type: :system) do
      SystemRecording.finish(page.driver.browser)
    end
  end
end
