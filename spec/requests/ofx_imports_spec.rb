# frozen_string_literal: true

require "rails_helper"

RSpec.describe "OFX import" do
  it "asks for an account first, and then for the file" do
    get new_ofx_import_path
    expect(response).to redirect_to(new_account_path(for: "ofx_import"))

    account = create(:account, name: "Conta Um")
    create(:account)
    post ofx_import_path, params: { ofx_import: { file: "x", account_id: "" } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(page.css("main form p").map { it.text.squish }).to eq(["Escolha o arquivo OFX que você baixou do banco.", "Escolha de qual conta ou cartão é o arquivo."])

    file = ofx_upload(ofx(ofx_transaction("1", "LOJA", "-1.00", "2026-12-01")))
    post ofx_import_path, params: { ofx_import: { file:, account_id: account.id } }
    expect(response).to redirect_to(review_path)
    expect(flash[:notice]).to eq("1 lançamento novo em Conta Um.")
  end
end
