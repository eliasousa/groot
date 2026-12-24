# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Hiding the values" do
  it "leaves only the percentages, on every page, until they are shown again" do
    portfolio = create_worked_example(Portfolio.current)
    portfolio.holdings.update_all(price_updated_at: Time.current)
    portfolio.update!(prices_checked_at: Time.current)
    portfolio.contributions.build(amount: "5.000").tap(&:suggest).record

    visit portfolio_path
    expect(page).to have_css("dd", text: /R\$ [\d.]+,\d\d/)
    fill_in "Quantidade de LOGI11", with: "40"
    click_button "Esconder valores"

    within("#portfolio") do
      expect(page).to have_css("dd", exact_text: "••••")
      expect(page).to have_css("li", text: /LOGI11.*Nota 4.*\d,\d%/m)
      expect(page).to have_no_css("li, h2 + p", text: "R$")
      expect(page).to have_no_field("Quantidade de LOGI11")
      expect(page).to have_no_field("Valor atual de Tesouro")
    end
    click_button "Mostrar valores"
    expect(page).to have_field("Quantidade de LOGI11", with: "40")
    click_button "Esconder valores"
    click_link "Descartar"

    click_link "Editar LOGI11"
    expect(page).to have_field("Ticker", with: "LOGI11")
    expect(page).to have_no_field("Quantidade")

    click_link "Histórico"
    expect(page).to have_css("li li", exact_text: "LOGI11\n48,3%", normalize_ws: false)
    expect(page).to have_no_css("main", text: "R$")

    click_link "Aporte"
    fill_in "Quanto vai aportar", with: "1.000"
    click_button "Calcular"
    expect(page).to have_css("th", text: "Parte do aporte")
    expect(page).to have_no_css("table, dl", text: "R$")

    refresh
    expect(page).to have_no_css("table, dl", text: "R$")
    click_button "Mostrar valores"
    expect(page).to have_css("table", text: "R$")
  end
end
