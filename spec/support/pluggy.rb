# frozen_string_literal: true

# Answers as Pluggy does, for one connection. What an example cares about is said; the rest is what a bank usually sends.
module PluggyHelpers
  PLUGGY = "https://#{Pluggy::Client::HOST}"

  def stub_pluggy_auth(status: 200)
    stub_request(:post, "#{PLUGGY}/auth").to_return(status:, body: { apiKey: "chave" }.to_json)
  end

  def stub_item(id, status: "UPDATED", updated_at: Time.current, bank: "Banco Um")
    stub_pluggy_auth
    body = { id:, status:, connector: { name: bank }, lastUpdatedAt: updated_at&.utc&.iso8601(3) }
    stub_request(:get, "#{PLUGGY}/items/#{id}").to_return(body: body.to_json)
  end

  # `accounts` has the transactions of each account, by its data.
  def stub_bank(id, accounts, **item)
    stub_item(id, **item)
    stub_request(:get, "#{PLUGGY}/accounts?itemId=#{id}").to_return(body: { results: accounts.keys }.to_json)
    accounts.each do |account, transactions|
      stub_request(:get, "#{PLUGGY}/v2/transactions?accountId=#{account[:id]}").
        to_return(body: { results: transactions, next: nil }.to_json)
      stub_bills(account[:id])
    end
  end

  def stub_bills(account_id, bills = [])
    stub_request(:get, "#{PLUGGY}/bills?accountId=#{account_id}").to_return(body: { results: bills }.to_json)
  end

  def bank_account(id = "conta", **data)
    { id:, type: "BANK", name: "Conta corrente", number: "0001/12345-6", balance: 100.5, **data }
  end

  def bank_card(id = "cartao", **data)
    { id:, type: "CREDIT", name: "Cartão Gold", number: "1111", balance: 900, **data }
  end

  def transaction(id, description, amount, on: Date.current, card: nil, **data)
    credit = card ? amount.negative? : amount.positive?
    {
      id:, description:, amount:, type: credit ? "CREDIT" : "DEBIT", date: on.in_time_zone.utc.iso8601(3),
      creditCardMetadata: card, **data
    }
  end
end

RSpec.configure do |config|
  config.include PluggyHelpers
end
