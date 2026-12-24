# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Bank accesses" do
  let(:id) { SecureRandom.uuid }
  let(:params) { { bank_access: { name: "Ana", client_id: SecureRandom.uuid, client_secret: "segredo", item_ids: id } } }

  before { stub_item(id) && stub_bank(id, {}) }

  it "connects a person's banks and reads them right away" do
    stub_bank(id, { bank_account => [transaction("a", "LOJA", -1)] })
    get bank_accesses_path
    expect(page.text).to include("Palpites da IA desligados")
    get new_bank_access_path
    expect(page.css("main ol li").size).to eq(3)

    post(bank_accesses_path, params:)

    expect(response).to redirect_to(bank_accesses_path)
    expect(Entry.count).to eq(1)
    follow_redirect!
    expect(page.text.squish).to include("Ana Banco Um Atualizado pelo banco em", "Conta corrente")
  end

  it "says what is missing, and never shows the secret" do
    post bank_accesses_path, params: { bank_access: { name: "", client_id: "x", client_secret: "segredo", item_ids: "y" } }

    expect(response).to have_http_status(:unprocessable_content)
    expect(page.css("main form p").map { it.text.squish }).to include("Informe de quem são as contas.", /\ACole o Client ID inteiro/, /\ACole ao menos um itemId/)
    expect(response.body).not_to include("segredo")
  end

  it "changes one keeping the secret, and removes it keeping what it brought" do
    access = create(:bank_access, item_ids: id)
    account = create(:account, bank_connection: access.bank_connections.sole)
    get edit_bank_access_path(access)
    expect(page.text).to include("Já está guardado.")

    patch bank_access_path(access), params: { bank_access: { name: "Bia", client_secret: "" } }
    expect(response).to have_http_status(:see_other)
    expect(access.reload).to have_attributes(name: "Bia", client_secret: "segredo")
    patch bank_access_path(access), params: { bank_access: { name: "" } }
    expect(response).to have_http_status(:unprocessable_content)

    delete bank_access_path(access)
    expect(flash[:notice]).to start_with("Acesso de Bia removido.")
    expect(account.reload.bank_connection).to be_nil
  end
end
