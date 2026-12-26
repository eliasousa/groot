# frozen_string_literal: true

require "net/http"

# What may go wrong on the way to a service, whichever it is.
module Network
  FAILURES = [
    SocketError, SystemCallError, IOError, Timeout::Error, OpenSSL::SSL::SSLError, Net::HTTPBadResponse, JSON::ParserError
  ].freeze
end
