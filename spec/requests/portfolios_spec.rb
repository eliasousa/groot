# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Portfolio" do
  let(:portfolio) { Portfolio.current }

  def rows(*holdings)
    holdings.each_with_index.to_h { |(holding, values), index| [index.to_s, { id: holding.id, **values }] }
  end

  describe "GET /" do
    it "invites to add the first holding" do
      get root_path

      expect(response).to have_http_status(:ok)
      expect(page.at_css("h2").text).to eq("Sua carteira está vazia")
    end

    it "shows what each holding and class are worth, and their part of the portfolio" do
      portfolio.update!(dollar_rate: "5,40")
      create(:holding, portfolio:, name: "ACAO3", quantity: "100", price: "40")
      create(:holding, :international, portfolio:, name: "TECH", quantity: "5", price: "200")
      create(:holding, :fixed_income, portfolio:, name: "Tesouro", institution: "Banco A", amount: "600")

      get root_path

      text = page.text.squish
      expect(text).to include("Total R$ 10.000,00")
      expect(text).to include("Ações nacionais R$ 4.000,00 · 40,0%")
      expect(text).to include("Ações internacionais R$ 5.400,00 · 54,0%")
      expect(text).to include("Renda fixa R$ 600,00 · 6,0%")
      expect(text).to include("Banco A")
      expect(page.at_css("[aria-label='Preço de TECH']")["value"]).to eq("200,00")
      expect(page.at_css("[aria-label='Quantidade de TECH']")["value"]).to eq("5")
    end

    it "says what is missing to price an holding, and which ones are paused" do
      create(:holding, portfolio:, price: nil)
      create(:holding, :international, portfolio:)
      create(:holding, portfolio:, paused: true)

      get root_path

      expect(page.text).to include("Falta o preço", "Falta o dólar")
      expect(page.text.scan("Aportes pausados").size).to eq(1)
    end
  end

  it "loads the font from the asset pipeline" do
    get root_path

    expect(page.at_css("link[rel=preload]")["href"]).to start_with("/assets/archivo-latin-")
  end

  describe "PATCH /portfolio" do
    let!(:stock) { create(:holding, portfolio:, name: "ACAO3", quantity: "100", price: "40") }
    let!(:bond) { create(:holding, :fixed_income, portfolio:, name: "Tesouro", amount: "600") }

    it "corrects many holdings and the dollar at once" do
      patch portfolio_path, params: {
        portfolio: {
          dollar_rate: "5,6536",
          holdings_attributes: rows([stock, { quantity: "120", price: "41,37" }], [bond, { amount: "1.250,75" }])
        }
      }

      expect(response).to redirect_to(root_path)
      expect(flash[:notice]).to eq("Carteira atualizada.")
      expect(portfolio.reload.dollar_rate).to eq(BigDecimal("5.6536"))
      expect(stock.reload).to have_attributes(quantity: 120, price: BigDecimal("41.37"))
      expect(bond.reload.amount).to eq(BigDecimal("1250.75"))
    end

    it "saves nothing when one of them is wrong, and gives back what was typed" do
      patch portfolio_path, params: {
        portfolio: {
          dollar_rate: "5,40",
          holdings_attributes: rows([stock, { quantity: "cem", price: "41" }], [bond, { amount: "900" }])
        }
      }

      expect(response).to have_http_status(:unprocessable_content)
      expect(page.at_css("[role=alert]").text).to include("Nada foi salvo. Corrija os campos destacados.")
      expect(page.at_css("[aria-label='Quantidade de ACAO3']").to_h).to include("value" => "cem", "aria-invalid" => "true")
      expect(page.at_css("[aria-label='Valor atual de Tesouro']")["value"]).to eq("900,00")
      expect(bond.reload.amount).to eq(600)
      expect(portfolio.reload.dollar_rate).to be_nil
    end
  end
end
