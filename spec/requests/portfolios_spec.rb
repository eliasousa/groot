# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Portfolio" do
  let(:portfolio) { Portfolio.current }

  def rows(*holdings)
    holdings.each_with_index.to_h { |(holding, values), index| [index.to_s, { id: holding.id, **values }] }
  end

  describe "GET /" do
    it "invites to add the first holding" do
      get portfolio_path

      expect(response).to have_http_status(:ok)
      expect(page.at_css("h2").text).to eq("Sua carteira está vazia")
    end

    it "shows what each holding and class are worth, and their part of the portfolio" do
      portfolio.update!(dollar_rate: "5,40")
      create(:holding, portfolio:, name: "ACAO3", quantity: "100", price: "40")
      create(:holding, :international, portfolio:, name: "TECH", quantity: "5", price: "200")
      create(:holding, :fixed_income, portfolio:, name: "Tesouro", institution: "Banco A", amount: "600")

      get portfolio_path

      text = page.text.squish
      expect(text).to include("Total R$ 10.000,00")
      expect(text).to include("Ações nacionais R$ 4.000,00 · 40,0%")
      expect(text).to include("Ações internacionais R$ 5.400,00 · 54,0%")
      expect(text).to include("Renda fixa R$ 600,00 · 6,0%")
      expect(text).to include("Banco A")
      expect(text).to include("US$ 200,00")
      expect(page.at_css("[aria-label='Quantidade de TECH']")["value"]).to eq("5")
    end

    it "says what is missing to price an holding, and which ones are paused" do
      create(:holding, portfolio:, price: nil)
      create(:holding, :international, portfolio:)
      create(:holding, portfolio:, paused: true)

      get portfolio_path

      expect(page.text).to include("Falta o preço", "Falta o dólar")
      expect(page.text.scan("Fora: aportes pausados").size).to eq(1)
    end
  end

  it "compares the classes and the holdings with the goals, once there are some" do
    create(:holding, :fixed_income, portfolio:, typed_score: 9)
    get portfolio_path
    expect(page.text).to include("Defina quanto quer ter em cada classe").and exclude("Atual e meta")

    create_worked_example(portfolio)
    portfolio.holdings.find_by!(name: "SHOP11").answers.first.destroy!
    get portfolio_path

    rows = page.css("main form li").to_h { [it.at_css("a").text.strip, it.text.squish] }
    expect(rows["ACAO3"]).to include("Nota 9", "Comprar", "ideal 16,1%")
    expect(rows["BANCO4"]).to include("Nota 5", "Aguardar")
    expect(rows["RISCO3"]).to include("Nota -3", "Fora: nota não é maior que 0")
    expect(rows["SHOP11"]).to include("Nota 1 · 1 sem resposta")
    expect(page.at_css("[aria-labelledby=allocation]").text.squish).to include("REITs 3,7% · meta 5%")
  end

  it "has in green only the classes below their goals, by the number that is shown" do
    create_worked_example(portfolio)
    get portfolio_path

    # What the REITs lack to be at 5% is too little to be shown.
    classes = page.css("[aria-labelledby=allocation] li")
    expect(classes.map { it.text.squish }).to include("REITs 5,0% · meta 5%")
    expect(classes.select { it.at_css(".bg-primary") }.map { it.at_css("span").text }).to eq(["Fundos imobiliários"])
  end

  it "colors cheap and expensive stocks, leaving fair ones plain" do
    create(:holding, portfolio:, name: "BARATA3", price: "20", manual_fair_price: "30")
    create(:holding, portfolio:, name: "JUSTA3", price: "30", manual_fair_price: "30")
    create(:holding, portfolio:, name: "CARA3", price: "40", manual_fair_price: "30")
    create(:holding, portfolio:, name: "SEM3", price: "40")

    get portfolio_path

    tags = page.css("main form li").to_h { [it.at_css("a").text.strip, it] }
    expect(tags["BARATA3"].at_css("p.bg-success-soft.text-success-ink").text).to eq("Barata")
    expect(tags["CARA3"].at_css("p.bg-warning-soft.text-warning-ink").text).to eq("Cara")
    expect(tags["JUSTA3"].css("p").map(&:text)).to include("Justa")
    expect(tags["JUSTA3"].css("p[class*=bg-]")).to be_empty
    expect(tags["SEM3"].css("p[class*=bg-]")).to be_empty
  end

  it "loads the font from the asset pipeline" do
    get portfolio_path

    expect(page.at_css("link[rel=preload]")["href"]).to start_with("/assets/archivo-latin-")
  end

  describe "PATCH /portfolio" do
    let!(:stock) { create(:holding, portfolio:, name: "ACAO3", quantity: "100", price: "40") }
    let!(:bond) { create(:holding, :fixed_income, portfolio:, name: "Tesouro", amount: "600") }

    it "corrects many holdings at once" do
      patch portfolio_path, params: {
        portfolio: {
          holdings_attributes: rows([stock, { quantity: "120" }], [bond, { amount: "1.250,75" }])
        }
      }

      expect(response).to redirect_to(portfolio_path)
      expect(flash[:notice]).to eq("Carteira atualizada.")
      expect(stock.reload).to have_attributes(quantity: 120, price: 40)
      expect(bond.reload.amount).to eq(BigDecimal("1250.75"))
    end

    it "saves nothing when one of them is wrong, and gives back what was typed" do
      patch portfolio_path, params: {
        portfolio: {
          holdings_attributes: rows([stock, { quantity: "cem" }], [bond, { amount: "900" }])
        }
      }

      expect(response).to have_http_status(:unprocessable_content)
      expect(page.at_css("[role=alert]").text).to include("Nada foi salvo. Corrija os campos destacados.")
      expect(page.at_css("[aria-label='Quantidade de ACAO3']").to_h).to include("value" => "cem", "aria-invalid" => "true")
      expect(page.at_css("[aria-label='Valor atual de Tesouro']")["value"]).to eq("900,00")
      expect(bond.reload.amount).to eq(600)
    end

    it "gives back an amount that isn't a number" do
      bond.update!(typed_score: 5)
      portfolio.update!(fixed_income_goal: 100)

      patch portfolio_path, params: { portfolio: { holdings_attributes: rows([bond, { amount: "mil" }]) } }

      expect(response).to have_http_status(:unprocessable_content)
    end
  end
end
