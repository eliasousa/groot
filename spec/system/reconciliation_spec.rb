# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Checking what was typed against a bill" do
  before { travel_to Time.zone.local(2026, 12, 10, 12) }

  def write(name, content)
    Rails.root.join("tmp", name).tap { it.binwrite(content) }.to_s
  end

  it "shows what doesn't match and adjusts it" do
    card = create(:account, :card, name: "Cartão Um")
    { "Feira" => [-45_90, 20], "Mercado" => [-210_00, 12], "Cinema" => [-64_00, 24] }.each do |description, (amount_cents, day)|
      create(:entry, :confirmed, account: card, description:, amount_cents:, occurred_on: Date.new(2026, 11, day))
    end

    visit entries_path
    click_link "Conferir"
    attach_file "Fatura ou extrato", write("fatura.pdf", pdf(
      "Vencimento 10/12/2026        Total da fatura R$ 349,50", "12/11  MERCADO BOM            210,00",
      "20/11  FEIRA LIVRE             49,50", "28/11  POSTO SUL               90,00", "29/11  PAGAMENTO EFETUADO     500,00-"
    ))
    click_button "Conferir"

    expect(page).to have_css("h1", text: "Conferir Cartão Um")
    expect(page).to have_text("De 12/11 a 29/11 · 1 lançamento bate")
    expect(page).to have_checked_field("Lançar POSTO SUL")
    expect(page).to have_unchecked_field("Lançar PAGAMENTO EFETUADO")
    expect(page).to have_text("No arquivo: FEIRA LIVRE")
    expect(page).to have_text("Selecionados 2")
    check "Remover Cinema"
    expect(page).to have_text("Selecionados 3")
    click_button "Aplicar ajustes"

    expect(page).to have_text("3 ajustes feitos em Cartão Um.")
    expect(page).to have_css("h1", text: "Revisar")
    expect(page).to have_text("POSTO SUL")
    expect(card.entries.pluck(:description, :amount_cents)).to contain_exactly(["Feira", -49_50], ["Mercado", -210_00], ["POSTO SUL", -90_00])
  end
end
