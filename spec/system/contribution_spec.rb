# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Making a contribution" do
  it "calculates, records and undoes it" do
    portfolio = create_worked_example(Portfolio.current)
    portfolio.holdings.update_all(price_updated_at: Time.current)
    portfolio.update!(prices_checked_at: Time.current)

    visit root_path
    click_link "Aporte"
    fill_in "Quanto vai aportar", with: "5.000"
    choose "Proporcional"
    click_button "Calcular"

    expect(page).to have_css("tr", text: /LOGI11.*16.*R\$ 2\.400,00/m)
    expect(page).to have_text("Como a carteira fica")
    click_button "Registrar na carteira"

    expect(page).to have_text("Aporte registrado.")
    expect(page).to have_css("li", text: "SHOP11 · 2")
    click_link "Carteira"
    expect(page).to have_field("Quantidade de LOGI11", with: "36")

    click_link "Histórico"
    accept_confirm { click_button "Desfazer este aporte" }

    expect(page).to have_text("Aporte desfeito.")
    click_link "Carteira"
    expect(page).to have_field("Quantidade de LOGI11", with: "20")
  end
end
