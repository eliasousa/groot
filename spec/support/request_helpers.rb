# frozen_string_literal: true

module RequestHelpers
  def page
    body = response.parsed_body
    body.is_a?(String) ? Nokogiri::HTML(body) : body
  end
end

RSpec.configure do |config|
  config.include RequestHelpers, type: :request
end
