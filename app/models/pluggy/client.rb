# frozen_string_literal: true

require "net/http"

# Reads one owner's connections with their credentials.
class Pluggy::Client
  HOST = "api.pluggy.ai"
  FAILURES = [SocketError, SystemCallError, IOError, Timeout::Error, OpenSSL::SSL::SSLError, JSON::ParserError].freeze

  def initialize(client_id, client_secret)
    @client_id = client_id
    @client_secret = client_secret
  end

  def item(id) = get("/items/#{id}")

  def accounts(item_id) = get("/accounts?#{{ itemId: item_id }.to_query}").fetch("results")

  def bills(account_id) = get("/bills?#{{ accountId: account_id }.to_query}").fetch("results")

  # They come in pages, and each one brings the query of the next.
  def transactions(account_id)
    query = "?#{{ accountId: account_id }.to_query}"
    results = []
    while query
      page = get("/v2/transactions#{query}")
      results.concat(page.fetch("results"))
      query = page["next"]
    end
    results
  end

  private

  def get(path)
    @api_key ||= send_request(
      Net::HTTP::Post.new("/auth").tap { it.body = { clientId: @client_id, clientSecret: @client_secret }.to_json }
    ).fetch("apiKey")
    send_request(Net::HTTP::Get.new(path))
  end

  def send_request(request)
    request["Content-Type"] = "application/json"
    request["X-API-KEY"] = @api_key if @api_key
    response = Net::HTTP.start(HOST, use_ssl: true, open_timeout: 10, read_timeout: 60) { it.request(request) }

    case response
    when Net::HTTPSuccess then JSON.parse(response.body, decimal_class: BigDecimal)
    when Net::HTTPUnauthorized, Net::HTTPForbidden then raise Pluggy::Unauthorized
    when Net::HTTPNotFound then raise Pluggy::NotFound
    # An id with the wrong format is a connection that doesn't exist, and wrong credentials may be a bad request too.
    when Net::HTTPBadRequest then raise @api_key ? Pluggy::NotFound : Pluggy::Unauthorized
    else raise Pluggy::Unavailable, response.code
    end
  rescue *FAILURES => error
    raise Pluggy::Unavailable, error.message
  end
end
