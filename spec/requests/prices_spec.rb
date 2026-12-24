# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Prices" do
  let(:portfolio) { Portfolio.current }

  def status = page.at_css("[data-prices-target=status]").text

  it "updates them and says when they are from" do
    create(:holding, :international, portfolio:, name: "DIA", quantity: "2", price: nil)
    stub_quotes("BRL=X" => 5, "DIA" => 500)

    travel_to Time.zone.local(2026, 12, 23, 17, 5) do
      patch prices_path
      expect(response).to redirect_to(portfolio_path)
      expect(flash[:notice]).to eq("Preços atualizados.")
      follow_redirect!
    end

    expect(status).to eq("Preços de 23 de dezembro, 17:05.")
    expect(page.text.squish).to include("Total R$ 5.000,00", "Dólar: R$ 5,00", "US$ 500,00")
  end

  it "says when they couldn't be updated, and which ones still count" do
    create(:holding, portfolio:)
    portfolio.update!(dollar_rate: 5, dollar_rate_updated_at: Time.zone.local(2026, 12, 22, 17, 5))
    stub_quotes_unavailable

    patch prices_path
    expect(flash[:alert]).to eq("Não foi possível buscar os preços. Tente de novo em alguns minutos.")
    follow_redirect!

    expect(status).to eq("Não foi possível buscar os preços. Continuam valendo os de 22 de dezembro, 17:05.")
    expect(page.text).not_to include("Ticker não encontrado")
  end

  it "points out the ticker that wasn't found, unless its price was typed by hand" do
    create(:holding, portfolio:, name: "NOVA3", price: nil)
    create(:holding, portfolio:, name: "SAIU3", price: "10", price_updated_at: Time.zone.local(2026, 12, 1, 10))
    create(:holding, portfolio:, name: "FORA3", manual_price: "7,50", quantity: "10")
    stub_quotes("BRL=X" => 5)

    patch prices_path
    follow_redirect!

    rows = page.css("main li").to_h { [it.at_css("a").text.strip, it.text.squish] }
    expect(rows["NOVA3"]).to include("Falta o preço", "Ticker não encontrado.").and exclude("O preço é de")
    expect(rows["SAIU3"]).to include("Ticker não encontrado.", "O preço é de 01 de dezembro, 10:00.")
    expect(rows["FORA3"]).to include("R$ 7,50 Preço manual", "R$ 75,00").and exclude("não encontrado")
  end
end
