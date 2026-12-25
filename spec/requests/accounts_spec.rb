# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Accounts" do
  it "adds one, and goes back to what needed it" do
    get new_account_path(for: "entry")
    expect(page.at_css("input[name=for]")["value"]).to eq("entry")
    post accounts_path, params: { account: { name: "", kind: "card" } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(page.text).to include("Informe o nome da conta ou do cartão.")

    post accounts_path, params: { account: { name: "Carteira", kind: "checking" }, for: "entry" }
    expect(response).to redirect_to(new_entry_path(account: Account.sole.id))
    post accounts_path, params: { account: { name: "Cartão Azul", kind: "card" }, for: "ofx_import" }
    expect(response).to redirect_to(new_ofx_import_path(account: Account.last.id))
    post accounts_path, params: { account: { name: "Conta Dois", kind: "checking" } }
    expect(response).to redirect_to(bank_accesses_path)
    follow_redirect!
    expect(page.css("[aria-labelledby=unconnected] li p").map { it.text.squish }).to eq(["Carteira · conta", "Conta Dois · conta", "Cartão Azul · cartão"])
  end

  it "renames and removes only what has no bank" do
    account = create(:account, name: "Carteira")
    create_list(:entry, 2, account:)
    get edit_account_path(account)
    expect(response.body).to include("Remover Carteira e 2 lançamentos?")

    patch account_path(account), params: { account: { name: "" } }
    expect(response).to have_http_status(:unprocessable_content)
    patch account_path(account), params: { account: { name: "Dinheiro", kind: "card" } }
    expect(account.reload).to have_attributes(name: "Dinheiro", kind: "checking")
    delete account_path(account)
    expect([Account.count, Entry.count]).to eq([0, 0])

    delete account_path(create(:account, bank_connection: create(:bank_connection)))
    expect(response).to have_http_status(:not_found)
  end
end
