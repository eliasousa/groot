# frozen_string_literal: true

require "rails_helper"

RSpec.describe "The everyday part" do
  before do
    travel_to Time.zone.local(2026, 12, 20, 12)
    Pluggy::Sample.load
  end

  def item(description) = find("li[id^=item-]", text: description, match: :first)

  it "goes from what the banks brought to the budget" do
    visit overview_path
    click_link "14 lançamentos para revisar"
    expect(page).to have_css("h1", text: "Revisar")
    expect(page).to have_css("h1 + p", text: "14 lançamentos")
    expect(page).to have_css("[role=alert]", text: "Bradesco")

    # What is left out stays that way while the rest changes around it.
    within("#certain") { uncheck "Confirmar MERCADO BOM" }
    click_button "Aceitar Prazeres para CINEMA CENTRAL"
    expect(page).to have_css("h1 + p", text: "13 lançamentos")
    expect(page).to have_unchecked_field("Confirmar MERCADO BOM")

    click_button "Carro, trocar a categoria de UBER TRIP", match: :first
    within("dialog") { click_button "Fechar" }
    expect(page).to have_no_css("dialog[open]")
    within("#certain") do
      expect(page).to have_text("Selecionados 5")
      click_button "Confirmar"
    end
    expect(page).to have_css("h1 + p", text: "8 lançamentos")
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
    expect(page).to have_text("Selecionados 2")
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
    expect(find("main li", text: "Custos Fixos")).to have_css("[class*=bg-tone-]")
    click_link "Ajustar valores do mês"
    fill_in "Prazeres", with: "2.000"
    click_button "Salvar"
    expect(page).to have_css("li", text: /Prazeres.*Disponível.*ajustado/m)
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

  it "fits in a phone, with the menu within reach", :phone do
    page.current_window.resize_to(390, 844)
    visit overview_path

    within("nav[aria-label=Principal]") do
      expect(page).to have_css("a", count: 5)
      click_link "Mais"
    end
    expect(page).to have_css("h1", text: "Mais")
    within("main") { click_link "Conexões" }
    expect(page).to have_css("h1", text: "Conexões")
    expect(page).to have_css("nav [aria-current=page]", text: "Mais")

    [overview_path, review_path, entries_path, budget_path, payables_path, categories_path, accuracy_path].each do |path|
      visit path
      expect(page).to have_css("h1")
      expect(evaluate_script("document.documentElement.scrollWidth <= window.innerWidth")).to be(true), "#{path} scrolls sideways"
    end

    # The bar never covers what is to be confirmed.
    visit review_path
    button = find("#certain button", text: "Confirmar")
    expect(button.evaluate_script("this.getBoundingClientRect().bottom")).
      to be < find("nav[aria-label=Principal]").evaluate_script("this.getBoundingClientRect().top")
  ensure
    page.current_window.resize_to(1400, 1400)
  end
end
