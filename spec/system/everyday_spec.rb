# frozen_string_literal: true

require "rails_helper"

RSpec.describe "The everyday part" do
  before { Pluggy::Sample.load }

  def item(description) = find("li[id^=item-]", text: description, match: :first)

  it "goes from what the banks brought to the budget" do
    visit review_path
    expect(page).to have_text("14 lançamentos para revisar.")
    expect(page).to have_css("[role=alert]", text: "Bradesco")

    # What is left out stays that way while the rest changes around it.
    within("#certain") { uncheck "Confirmar MERCADO BOM" }
    click_button "Aceitar Prazeres para CINEMA CENTRAL"
    expect(page).to have_text("13 lançamentos para revisar.")
    expect(page).to have_unchecked_field("Confirmar MERCADO BOM")

    click_button "Carro, trocar a categoria de UBER TRIP", match: :first
    within("dialog") { click_button "Fechar" }
    expect(page).to have_no_css("dialog[open]")
    click_button "Confirmar 5"
    expect(page).to have_text("8 lançamentos para revisar.")
    within("#certain") { expect(page).to have_css("li", count: 1) }

    # A certainty that is changed starts over.
    click_button "Mercado, trocar a categoria de MERCADO BOM"
    within("dialog") do
      expect(page).to have_no_button("Salário")
      click_button "Casa"
    end
    expect(page).to have_no_css("#certain")

    click_button "Não é transferência"
    expect(page).to have_no_button("Não é transferência")
    check "Selecionar PIX ENVIADO MARIA"
    check "Selecionar PIX ENVIADO JOAO PEREIRA"
    expect(page).to have_text("2 selecionados")
    find("[data-selection-target=bar]").click_button("Escolher categoria")
    within("dialog") { click_button "Prazeres" }
    expect(page).to have_no_css("li", text: "PIX ENVIADO")

    click_button "Escolher categoria de ESTORNO MERCADO BOM"
    within("dialog") do
      expect(page).to have_button("Salário")
      click_button "Mercado"
    end
    expect(page).to have_no_css("li", text: "ESTORNO")

    click_link "Orçamento"
    click_link "Ajustar valores do mês"
    fill_in "Prazeres", with: "2.000"
    click_button "Salvar"
    expect(page).to have_css("li", text: /Prazeres.*ajustado.*Disponível/m)
    click_link "Mudar percentuais"
    fill_in "Metas", with: "20"
    expect(page).to have_text("Soma: 96%. Faltam 4 pontos para fechar 100%.")
    fill_in "Conhecimento", with: "5"
    click_button "Salvar"
    expect(page).to have_text("Percentuais atualizados.")

    find("main li a", text: "Prazeres").click
    expect(page).to have_css("h1", text: "Lançamentos")
    expect(page).to have_css("li[id^=entry-]", text: "PIX ENVIADO MARIA")
    click_button "Prazeres, trocar a categoria de PIX ENVIADO MARIA"
    within("dialog") { click_button "Viagens" }
    expect(page).to have_no_css("li[id^=entry-]", text: "PIX ENVIADO MARIA")

    click_button "Esconder valores"
    expect(page).to have_no_css("main li", text: "R$")
    click_link "Orçamento"
    expect(page).to have_css("h1", text: "Orçamento")
    expect(page).to have_no_css("main", text: "R$")
  end
end
