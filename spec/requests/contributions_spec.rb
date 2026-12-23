# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Contributions" do
  let(:portfolio) { Portfolio.current }

  def text = page.at_css("main").text.squish

  describe "GET /contributions/new" do
    it "asks for the goals first" do
      get new_contribution_path

      expect(text).to include("Defina quanto quer ter em cada classe")
      expect(page.at_css("main form")).to be_nil
    end

    context "with goals" do
      before do
        create_worked_example(portfolio)
        portfolio.holdings.update_all(price_updated_at: Time.current)
        portfolio.update!(prices_checked_at: Time.current)
      end

      def suggest(**params) = get(new_contribution_path, params: { contribution: { mode: "auvp", **params } })

      it "asks for the amount" do
        get new_contribution_path

        expect(page.css("main input[type=radio][checked]").map { it["value"] }).to eq(["auvp"])
        expect(text).not_to include("O que comprar")
      end

      it "tells what to buy, what is left and how the portfolio will be" do
        suggest(amount: "5.000")

        rows = page.css("main tbody tr").map { it.text.squish }
        expect(rows.first).to eq("LOGI11 Fundos imobiliários · Nota 4 17 R$ 2.550,00")
        expect(rows).to include("Tesouro Renda fixa · Nota 10 – R$ 234,60")
        expect(text).to include("Total R$ 4.878,02", "Sobra R$ 121,98", "Como a carteira fica")
        expect(page.at_css("#contribution_amount")["value"]).to eq("5.000,00")
        expect(portfolio.contributions).to be_empty
      end

      it "explains the classes that got nothing" do
        portfolio.holdings.find_by!(name: "TECH").update!(paused: true, quantity: 1)
        portfolio.holdings.find_by!(name: "REIT").destroy!
        portfolio.holdings.find_by!(name: "LOGI11").update!(manual_price: "9.000", quantity: "0,1")

        suggest(amount: "1.000")

        expect(text).to include(
          "Ações internacionais: abaixo da meta, mas nenhum ativo pode receber. Aportes pausados: TECH.",
          "REITs: abaixo da meta, mas sem nenhum ativo na carteira.",
          "Fundos imobiliários: a parte desta classe não paga uma unidade."
        )
      end

      it "says when nothing can be bought" do
        Answer.delete_all
        portfolio.holdings.update_all(typed_score: nil)

        suggest(amount: "1.000")

        expect(text).to include("Nenhuma compra possível", "Sobra R$ 1.000,00").and exclude("Como a carteira fica")
      end

      it "brings old prices up to date before it counts" do
        portfolio.update!(prices_checked_at: 1.hour.ago)
        stub_quotes("BRL=X" => 5.4, "LOGI11.SA" => 170)

        suggest(amount: "5.000")

        expect(page.at_css("main tbody tr").text.squish).to include("LOGI11").and include("R$ 2.")
        expect(portfolio.holdings.find_by!(name: "LOGI11").price).to eq(170)
      end

      it "points out an amount that can't be invested" do
        {
          "" => "Informe o valor do aporte.", "0" => "Informe um valor maior que zero.",
          "mil" => "Informe um número com até 2 casas decimais, ex.: 1.200,50."
        }.each do |amount, message|
          suggest(amount:)

          expect(text).to include(message).and exclude("O que comprar")
        end
      end
    end
  end
end
