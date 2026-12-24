# frozen_string_literal: true

require "net/http"

class Organizze::Client
  HOST = "api.organizze.com.br"
  FAILURES = [SocketError, SystemCallError, IOError, Timeout::Error, OpenSSL::SSL::SSLError, JSON::ParserError].freeze

  def initialize(email, token)
    @email = email
    @token = token
  end

  def accounts = get("accounts")

  def credit_cards = get("credit_cards")

  def categories = get("categories")

  def transactions(month)
    get("transactions?#{{ start_date: month.beginning_of_month, end_date: month.end_of_month }.to_query}")
  end

  private

  def get(path)
    # It refuses a request that doesn't say which app is asking.
    request = Net::HTTP::Get.new("/rest/v2/#{path}", "User-Agent" => "Groot")
    request.basic_auth(@email, @token)
    response = Net::HTTP.start(HOST, use_ssl: true, open_timeout: 10, read_timeout: 60) { it.request(request) }

    case response
    when Net::HTTPSuccess then JSON.parse(response.body)
    when Net::HTTPUnauthorized, Net::HTTPForbidden then raise Organizze::Unauthorized
    else raise Organizze::Unavailable, response.code
    end
  rescue *FAILURES => error
    raise Organizze::Unavailable, error.message
  end
end
