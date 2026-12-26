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

      def suggest(**params) = get(new_contribution_path, params: { contribution: params })

      it "asks for the amount" do
        get new_contribution_path

        expect(page.at_css("#contribution_amount")["value"]).to be_nil
        expect(text).not_to include("O que comprar")
      end

      it "tells what to buy, what is left and how the portfolio will be" do
        suggest(amount: "5.000")

        rows = page.css("main tbody").map { it.text.squish }
        expect(rows.first).to eq("LOGI11 16 R$ 2.400,00 48,0% Fundos imobiliários · Nota 4 Deixar de fora")
        expect(rows).to include("Tesouro – R$ 234,60 4,7% Renda fixa · Nota 10 Deixar de fora")
        expect(text).to include("Total R$ 4.968,02 99,4%", "Sobra R$ 31,98 0,6%", "Como a carteira fica")
        expect(page.at_css("#contribution_amount")["value"]).to eq("5.000,00")
        expect(portfolio.contributions).to be_empty
      end

      it "explains the classes that got nothing" do
        portfolio.holdings.find_by!(name: "TECH").update!(paused: true, quantity: 1)
        portfolio.holdings.find_by!(name: "REIT").destroy!
        portfolio.holdings.find_by!(name: "SHOP11").update!(paused: true)
        portfolio.holdings.find_by!(name: "LOGI11").update!(manual_price: "9.000", quantity: "0,1")

        suggest(amount: "1.000")

        expect(text).to include(
          "Ações internacionais: abaixo da meta, mas nenhum ativo pode receber. Aportes pausados: TECH.",
          "REITs: abaixo da meta, mas sem nenhum ativo na carteira.",
          "Fundos imobiliários: a parte desta classe não paga uma unidade."
        )
      end

      it "tells whether a stock is cheap or expensive beside its fair price" do
        holding = portfolio.holdings.find_by!(name: "ACAO3")
        row = -> { suggest(amount: "5.000") && page.css("main tbody").map { it.text.squish }.find { it.start_with?("ACAO3") } }
        expect(row.call).to eq("ACAO3 28 R$ 1.120,00 22,4% Ações nacionais · Nota 9 Deixar de fora")

        holding.update!(earnings_per_share: 4, book_value_per_share: 10)
        expect(row.call).to include("Cara · 33,3% acima do preço justo de R$ 30,00")

        holding.update!(manual_fair_price: "50")
        expect(row.call).to include("Barata · 20,0% abaixo do preço justo de R$ 50,00")

        holding.update!(manual_fair_price: nil, earnings_per_share: -1)
        expect(row.call).to include("Sem preço justo: o lucro ou o patrimônio não é positivo")
      end

      it "leaves holdings out of this one, and puts them back" do
        suggest(amount: "5.000", accept_empty: "1")
        get page.at_css("a[aria-label='Deixar de fora LOGI11']")["href"]

        expect(page.css("main tbody").map(&:text).join).not_to include("LOGI11")
        expect(text).to include("Fora deste aporte LOGI11")
        expect(page.at_css("#contribution_amount")["value"]).to eq("5.000,00")
        expect(page.at_css("#contribution_accept_empty").key?("checked")).to be(true)
        expect(page.css("input[name='contribution[left_out_ids][]']").map { it["value"] }).to eq([Holding.find_by!(name: "LOGI11").id.to_s])

        get page.at_css("a[aria-label='Deixar de fora SHOP11']")["href"]
        expect(text).to include("Fundos imobiliários: abaixo da meta, mas nenhum ativo pode receber. Fora deste aporte: LOGI11 e SHOP11.")

        get page.at_css("a[aria-label='Incluir LOGI11']")["href"]
        expect(page.at_css("main tbody").text).to include("LOGI11").and exclude("SHOP11")
        expect(portfolio.holdings.where(paused: true)).to be_empty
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

        expect(page.at_css("main tbody").text.squish).to include("LOGI11").and include("R$ 2.")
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

  describe "recording a suggestion" do
    before { create_worked_example(portfolio) }

    let(:suggestion) do
      portfolio.contributions.build(amount: "5.000").tap(&:suggest)
    end
    let(:seal) { suggestion.seal }

    def holding(name) = Holding.find_by!(name:)

    it "puts the purchases in the portfolio and in the history, as they were on the screen" do
      seal
      Holding.update_all(price: 1)

      post contributions_path, params: { seal: }

      expect(response).to redirect_to(contributions_path)
      expect(flash[:notice]).to eq("Aporte registrado. As compras já estão na carteira.")
      expect(holding("LOGI11").quantity).to eq(36)
      expect(holding("TECH").quantity).to eq(BigDecimal("5.6641"))
      expect(holding("Tesouro").amount).to eq(BigDecimal("12234.6"))

      get contributions_path
      text = page.at_css("main").text.squish
      expect(text).to include(I18n.l(Date.current, format: :long), "R$ 4.968,02", "LOGI11 · 16 R$ 2.400,00", "Tesouro R$ 234,60")
    end

    it "doesn't record the same one twice" do
      2.times { post contributions_path, params: { seal: } }

      expect(flash[:alert]).to eq("Este aporte já estava registrado.")
      expect(holding("LOGI11").quantity).to eq(36)
      expect(Contribution.count).to eq(1)
    end

    it "refuses one that was changed on the way" do
      post contributions_path, params: { seal: "#{seal}x" }

      expect(response).to redirect_to(new_contribution_path)
      expect(flash[:alert]).to eq("Não foi possível ler a sugestão. Calcule de novo.")
      expect(Contribution.count).to eq(0)
    end

    it "records nothing when a holding of it is gone" do
      seal
      holding("LOGI11").destroy!

      post contributions_path, params: { seal: }

      expect(flash[:alert]).to eq("Nada foi registrado, porque LOGI11 não está mais na carteira. Calcule de novo.")
      expect(holding("ACAO3").quantity).to eq(100)
    end

    it "keeps the history when a holding is removed" do
      post contributions_path, params: { seal: }
      holding("LOGI11").destroy!

      get contributions_path

      expect(page.at_css("main").text).to include("LOGI11")
    end

    describe "undoing it" do
      let!(:contribution) do
        post contributions_path, params: { seal: }
        Contribution.last
      end

      it "takes the purchases out of the portfolio and of the history" do
        holding("ACAO3").destroy!

        delete contribution_path(contribution)

        expect(flash[:notice]).to eq("Aporte desfeito. As compras saíram da carteira.")
        expect(holding("LOGI11").quantity).to eq(20)
        expect(holding("BTC").quantity).to eq(BigDecimal("0.004"))
        expect(holding("Tesouro").amount).to eq(12_000)
        expect(Purchase.count).to eq(0)

        get contributions_path
        expect(page.at_css("main").text).to include("Os aportes que você registrar aparecem aqui")
      end

      it "is only for the last one" do
        portfolio.contributions.create!(amount: 10)

        delete contribution_path(contribution)

        expect(flash[:alert]).to eq("Só o último aporte pode ser desfeito.")
        expect(holding("LOGI11").quantity).to eq(36)
      end

      it "refuses to take out more than there is" do
        holding("LOGI11").update!(quantity: 15)

        delete contribution_path(contribution)

        expect(flash[:alert]).to include("a carteira tem menos de LOGI11 do que este aporte comprou")
        expect(holding("ACAO3").quantity).to eq(128)
        expect(Contribution.count).to eq(1)
      end
    end
  end
end
