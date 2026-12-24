# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Bringing the history from Organizze" do
  before do
    url = "https://#{Organizze::Client::HOST}/rest/v2"
    transaction = { id: 1, description: "BAR", amount_cents: -5_00, category_id: 1, date: Date.current, credit_card_id: nil }
    {
      "accounts" => [{ id: 7, name: "Conta Nova" }, { id: 8, name: "Conta PJ" }, { id: 9, name: "Conta Velha", archived: true }],
      "credit_cards" => [{ id: 7, name: "Cartão Gold" }], "categories" => [{ id: 1, name: "Lazer", parent_id: nil }]
    }.each { |path, body| stub_request(:get, "#{url}/#{path}").to_return(body: body.to_json) }
    stub_request(:get, "#{url}/transactions").with(query: hash_including({})).
      to_return(body: [{ **transaction, account_id: 7 }, { **transaction, id: 2, account_id: 8 }].to_json)
  end

  it "brings only the accounts that were chosen" do
    visit new_organizze_import_path
    fill_in "E-mail da sua conta no Organizze", with: "ana@example.com"
    fill_in "Token de acesso", with: "abc"
    click_button "Continuar"

    expect(page).to have_unchecked_field("Conta Velha · conta, arquivado")
    uncheck "Conta PJ"
    click_button "Trazer histórico"

    expect(page).to have_text("1 lançamento veio categorizado do Organizze.")
    expect(Account.pluck(:name)).to eq(["Conta Nova"])
  end
end
