# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Organizze import" do
  let(:url) { "https://#{Organizze::Client::HOST}/rest/v2" }

  it "asks for the account, and tells how many came" do
    get new_organizze_import_path
    expect(page.text).to include("últimos 24 meses")

    post organizze_import_path, params: { organizze_import: { email: "", token: "" } }
    expect(response).to have_http_status(:unprocessable_content)

    stub_request(:get, "#{url}/accounts").to_return(status: 401)
    post organizze_import_path, params: { organizze_import: { email: "ana@example.com", token: "abc" } }
    expect(page.at_css("[role=alert]").text).to include("recusou esse e-mail ou token")
    expect(response.body).not_to include("abc")

    stub_request(:get, /#{Regexp.escape(url)}/).to_return(body: "[]")
    stub_request(:get, "#{url}/accounts").to_return(body: [{ id: 7, name: "Nova" }, { id: 8, name: "Velha", archived: true }].to_json)
    post organizze_import_path, params: { organizze_import: { email: "ana@example.com", token: "abc" } }
    expect(page.css("fieldset label").map { it.text.squish }).to eq(["Nova · conta", "Velha · conta, arquivado"])
    expect(page.css("fieldset input[checked]").pluck("value")).to eq(["checking-7"])

    post organizze_import_path, params: { organizze_import: { email: "ana@example.com", token: "abc", accounts: ["", "checking-7"] } }
    expect(response).to redirect_to(review_path)
    expect(flash[:notice]).to eq("Nada novo para trazer do Organizze.")
  end

  it "brings nothing twice" do
    stub_request(:get, /#{Regexp.escape(url)}/).to_return(body: "[]")
    stub_request(:get, "#{url}/accounts").to_return(body: [{ id: 7, name: "Nova" }, { id: 8, name: "Velha" }].to_json)
    rows = [7, 8].map { { id: it, account_id: it, description: "Luz", amount_cents: -10_00, date: Date.current } }
    stub_request(:get, "#{url}/transactions").with(query: hash_including("start_date" => Date.current.beginning_of_month.to_s)).
      to_return(body: rows.to_json)

    2.times do
      post organizze_import_path, params: { organizze_import: { email: "ana@example.com", token: "abc", accounts: %w[checking-7 checking-8] } }
      expect(response).to redirect_to(review_path)
      expect(Entry.count).to eq(2)
    end
  end
end
