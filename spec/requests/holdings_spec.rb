# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Holdings" do
  let(:portfolio) { Portfolio.current }

  describe "GET /holdings/new" do
    it "asks for the class first" do
      get new_holding_path

      expect(page.css("main li a").map { it.text.strip }).to eq(AssetClass.all.map(&:name))
    end

    it "asks for the ticker and the quantity of a stock, and takes a price typed by hand" do
      get new_holding_path(asset_class: "international_stocks")

      expect(page.css("main label").map { it.text.strip }).to eq(
        ["Ticker", "Quantidade", "Preço manual (opcional)", "Nota digitada (opcional)", "Pausar aportes"]
      )
      expect(page.at_css("main form").text).to include("US$")
      expect(page.at_css("#holding_quantity")["value"]).to be_nil
    end

    it "asks for the name, the institution and the amount of fixed income" do
      get new_holding_path(asset_class: "fixed_income")

      expect(page.css("main label").map { it.text.strip }).to eq(
        ["Nome", "Instituição (opcional)", "Valor atual", "Nota", "Pausar aportes"]
      )
    end
  end

  describe "POST /holdings" do
    it "adds the holding to the portfolio" do
      post holdings_path, params: { holding: { asset_class_key: "crypto", name: "btc", quantity: "0,004", manual_price: "500.000" } }

      expect(response).to redirect_to(portfolio_path)
      expect(flash[:notice]).to eq("BTC adicionado à carteira.")
      expect(portfolio.holdings.sole).to have_attributes(name: "BTC", quantity: BigDecimal("0.004"), manual_price: 500_000)
    end

    it "points out what is wrong" do
      post holdings_path, params: { holding: { asset_class_key: "crypto", name: "", quantity: "muito" } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(page.text).to include("Informe como o ativo se chama.")
      expect(page.at_css("#holding_quantity")["value"]).to eq("muito")
      expect(portfolio.holdings).to be_empty
    end
  end

  describe "PATCH /holdings/:id" do
    let(:holding) { create(:holding, portfolio:, name: "ACAO3") }

    it "changes the holding, but not its class" do
      patch holding_path(holding), params: { holding: { name: "acao4", paused: "1", asset_class_key: "crypto" } }

      expect(response).to redirect_to(portfolio_path)
      expect(holding.reload).to have_attributes(name: "ACAO4", paused: true, asset_class_key: "national_stocks")
    end

    it "asks the questions of its class and keeps the answers" do
      first, second = holding.questions
      patch holding_path(holding), params: { holding: { replies: { first.id => "yes", second.id => "no" } } }
      expect(response).to redirect_to(portfolio_path)

      get edit_holding_path(holding)

      expect(page.css("fieldset").size).to eq(11)
      expect(page.css("input[checked][type=radio]").map { it["value"] }).to eq(%w[yes no])
      expect(page.at_css("[data-score-target=pending]").text).to eq("9 sem resposta")

      score_holding(holding.reload, 11)
      get edit_holding_path(holding)
      expect(page.at_css("[data-score-target=pending]").text).to eq("Todas respondidas")
    end

    it "puts the questions away while the score is typed" do
      patch holding_path(holding), params: { holding: { typed_score: "8" } }

      get edit_holding_path(holding)
      expect(page.at_css("#holding_typed_score")["value"]).to eq("8")
      expect(page.at_css("[data-score-target=answers]").key?("hidden")).to be(true)
      get portfolio_path
      expect(page.at_css("main").text.squish).to include("Nota 8").and exclude("sem resposta")
    end

    it "keeps the saved name in the title when the new one is refused" do
      patch holding_path(holding), params: { holding: { name: "" } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(page.at_css("h1").text).to eq("ACAO3")
    end
  end

  describe "DELETE /holdings/:id" do
    it "removes the holding" do
      holding = create(:holding, portfolio:, name: "ACAO3")

      delete holding_path(holding)

      expect(response).to redirect_to(portfolio_path)
      expect(flash[:notice]).to eq("ACAO3 removido da carteira.")
      expect(portfolio.holdings).to be_empty
    end
  end

  it "answers a missing holding as not found" do
    get edit_holding_path(id: 0)

    expect(response).to have_http_status(:not_found)
  end
end
