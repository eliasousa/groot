# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Making a contribution" do
  it "calculates, records and undoes it" do
    portfolio = create_worked_example(Portfolio.current)
    portfolio.holdings.update_all(price_updated_at: Time.current)
    portfolio.update!(prices_checked_at: Time.current)

    visit portfolio_path
    click_link "Aporte"
    fill_in "Quanto vai aportar", with: "5.000"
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

  it "shows what is cheap or expensive and leaves a stock out" do
    portfolio = create_worked_example(Portfolio.current)
    portfolio.holdings.find_by!(name: "ACAO3").update!(earnings_per_share: 4, book_value_per_share: 10, fundamentals_updated_at: Time.current)
    portfolio.holdings.update_all(price_updated_at: Time.current)
    portfolio.update!(prices_checked_at: Time.current)

    visit portfolio_path
    expect(page).to have_css("li", text: /ACAO3.*Cara/m)
    scroll_to find("h2", text: "Ações nacionais")
    click_link "Editar BANCO4"
    fill_in "Preço justo manual", with: "36"
    click_button "Salvar"
    expect(page).to have_css("li", text: /BANCO4.*Barata/m)

    scroll_to find("h2", text: "Ações nacionais")
    click_link "Editar ACAO3"
    expect(page).to have_text("33,3% acima do preço justo de R$ 30,00")
    click_link "Aporte"
    fill_in "Quanto vai aportar", with: "5.000"
    click_button "Calcular"

    expect(page).to have_css("tbody", text: /ACAO3.*Cara.*33,3% acima/m)
    click_link "Deixar de fora ACAO3"

    expect(page).to have_text("Fora deste aporte")
    expect(page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth")).to be(true)
    expect(page).to have_css("tbody", text: /BANCO4.*Barata.*16,7% abaixo/m)
    expect(page).to have_no_css("tr", text: "ACAO3")
    click_link "Incluir ACAO3"

    expect(page).to have_css("tr", text: "ACAO3")
    click_link "Deixar de fora ACAO3"
    expect(page).to have_no_css("tr", text: "ACAO3")
    click_button "Registrar na carteira"

    expect(page).to have_text("Aporte registrado.")
    expect(page).to have_no_css("li", text: "ACAO3")
  end
end
