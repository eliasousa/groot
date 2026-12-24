# frozen_string_literal: true

# The banks, through Open Finance. Pluggy reads each one once a day on its own; here we only ask for what it has.
module Pluggy
  # Nothing could be read now: no network, or a Pluggy that doesn't answer. Trying later may work.
  class Unavailable < StandardError; end

  # The Client ID or the Client Secret is wrong.
  class Unauthorized < StandardError; end

  # There is no such connection for these credentials.
  class NotFound < StandardError; end

  # Pluggy writes a day without its time alone or as midnight UTC, which would be the day before in Brazil.
  def self.date(value)
    return if value.blank?
    return Date.iso8601(value) if value.exclude?("T")

    time = Time.iso8601(value)
    time.utc.seconds_since_midnight.zero? ? time.utc.to_date : time.in_time_zone.to_date
  end

  def self.cents(value) = (value.to_d * 100).round
end
