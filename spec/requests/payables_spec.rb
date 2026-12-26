# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Bills to pay" do
  before { travel_to Time.zone.local(2026, 12, 24, 12) }

  def rows = page.css("main ul[role=list] li").map { it.text.squish }

  it "adds, changes and removes them" do
    get payables_path
    expect(page.text).to include("Nenhuma conta a pagar")
    get new_payable_path
    post payables_path, params: { payable: { description: "", amount: "", due_day: "abc" } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(page.css("[id$=-error]").map { it.text.squish }).
      to eq(["Informe o nome da conta.", "Informe o valor, mesmo que varie.", "Informe um dia de 1 a 31."])

    post payables_path, params: { payable: { description: "INSS", amount: "1.005,02", due_day: "20", bank_text: " " } }
    expect(flash[:notice]).to eq("INSS adicionada.")
    payable = Payable.sole
    expect(payable).to have_attributes(amount_cents: 1005_02, bank_text: nil)
    get payables_path
    expect(rows).to eq(["INSS R$ 1.005,02 •••• · Vence em 20/01"])

    get edit_payable_path(payable)
    expect(page.at_css("#payable_amount")["value"]).to eq("1.005,02")
    patch payable_path(payable), params: { payable: { amount: "zero" } }
    expect(response).to have_http_status(:unprocessable_content)
    patch payable_path(payable), params: { payable: { amount: "1100", due_day: "24" } }
    expect(payable.reload.amount_cents).to eq(1100_00)

    delete payable_path(payable)
    expect(Payable.count).to eq(0)
  end

  it "asks for them in the review until they are paid" do
    Category.start
    payable = create(:payable, description: "INSS", due_day: 24)
    found = create(:payable, description: "Aluguel", amount: "900", due_day: 26)
    create(:entry, :confirmed, amount_cents: -900_00, description: "PIX IMOBILIARIA")

    get review_path
    expect(page.at_css("main a[href='#{payables_path}']").text.squish).to eq("1 conta para pagar 1 já venceu ou vence hoje")
    get overview_path
    expect(page.css("[aria-labelledby=payables] li").map { it.text.squish }).to eq(["INSS R$ 200,00 •••• · Vence hoje Já paguei"])

    2.times { post payable_settlements_path(payable), params: { month: "2026-12" } }
    expect(response).to redirect_to(review_path)
    get review_path
    expect(page.at_css("main a[href='#{payables_path}']")).to be_nil

    get payables_path
    expect(rows).to eq([
      "INSS R$ 200,00 •••• · Vence em 24/01 A de 24/12 foi marcada como paga Desfazer",
      "Aluguel R$ 900,00 •••• · Vence em 26/01 Paga em 24/12: PIX IMOBILIARIA"
    ])
    expect(found.settlements).to be_empty

    delete payable_settlement_path(payable, payable.settlements.sole)
    travel 2.days
    get payables_path
    expect(rows.first).to eq("INSS R$ 200,00 •••• · Venceu em 24/12 Já paguei")
  end
end
