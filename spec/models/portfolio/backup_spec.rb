# frozen_string_literal: true

require "rails_helper"

RSpec.describe Portfolio::Backup do
  let(:portfolio) { create(:portfolio) }
  let(:backup) do
    defaults = Question.defaults.map do |question|
      {
        id: "p#{question[:default_number]}", diag: question[:questionnaire] == "stocks" ? "acoes" : "fiis",
        criterio: question[:criterion], texto: question[:text]
      }
    end
    {
      v: 1, dolar: 5.4, modo: "prop", zerados: true, ex: true, cotadoEm: nil, falhas: [],
      metas: { acoes_br: 40, acoes_int: 0, fiis: 0, reits: 0, cripto: 0, rf: 60, rf_int: 0 },
      perguntas: defaults + [{ id: "a1b2", diag: "acoes", criterio: "Minha", texto: "É boa?" }],
      ativos: [
        { id: "x1", classe: "acoes_br", nome: "ACAO3", qtd: 100, preco: 40.5, forca: 10, resp: { p0: "s", p1: "n", a1b2: "s", gone: "s" } },
        { id: "x2", classe: "rf", nome: "Tesouro", local: "Banco A", valor: 12_000.5, forca: 10, pausado: true, resp: {} },
        { id: "x3", classe: "cripto", nome: "BTC", forca: -2 }
      ],
      historico: [
        {
          data: "2026-11-05T12:00:00.000Z", total: 150.25,
          itens: [{ nome: "ACAO3", valor: 81, qtd: 2 }, { nome: "Tesouro", valor: 50, qtd: 0 }, { nome: "SAIU3", valor: 19.25, qtd: 1 }]
        }
      ]
    }
  end

  def restore(data = backup) = portfolio.restore_backup(data.is_a?(String) ? data : data.to_json)

  it "takes the place of the portfolio" do
    create(:holding, portfolio:, name: "VELHA3")
    portfolio.contributions.create!(amount: 10)

    expect(restore).to be(true)

    portfolio.reload
    expect(portfolio).to have_attributes(dollar_rate: BigDecimal("5.4"), national_stocks_goal: 40, fixed_income_goal: 60)
    stock, bond, crypto = %w[ACAO3 Tesouro BTC].map { |name| portfolio.holdings.find_by!(name:) }
    expect(portfolio.holdings.count).to eq(3)
    expect(stock).to have_attributes(quantity: 100, price: BigDecimal("40.5"), score: 1, unanswered: 9, paused: false)
    expect(bond).to have_attributes(institution: "Banco A", amount: BigDecimal("12000.5"), score: 10, paused: true)
    expect(crypto).to have_attributes(quantity: 0, price: nil, score: -2)
    expect(portfolio.questions.map(&:default_number)).to eq([*0..16, nil])
  end

  it "brings the history, with what is still in the portfolio linked to it" do
    restore

    contribution = portfolio.contributions.sole
    expect(contribution).to have_attributes(total: BigDecimal("150.25"), created_at: Time.utc(2026, 11, 5, 12))
    expect(contribution.purchases.map { [it.name, it.quantity, it.holding&.name] }).to eq(
      [["ACAO3", 2, "ACAO3"], ["Tesouro", nil, "Tesouro"], ["SAIU3", 1, nil]]
    )
    expect(contribution.undo).to be(true)
    expect(portfolio.holdings.find_by!(name: "ACAO3").quantity).to eq(98)
  end

  it "takes goals that don't add up, for the app to ask for them again" do
    portfolio.update!(national_stocks_goal: 100)

    expect(restore(backup.merge(metas: { acoes_br: 30 }, historico: nil))).to be(true)
    expect(portfolio.reload).to have_attributes(goals_total: 30, goals_set?: false)
  end

  describe "a file that isn't a valid backup" do
    before { create(:holding, portfolio:, name: "VELHA3") }

    def with_holding(**fields) = backup.merge(ativos: [backup[:ativos].first.merge(fields)])

    it "changes nothing" do
      item = { nome: "ACAO3", valor: 1, qtd: 1 }
      files = [
        "não é json", "\xFF", "[]", "{}", backup.merge(v: 2), backup.merge(metas: nil), backup.merge(ativos: nil),
        backup.merge(ativos: ["x"]), backup.merge(perguntas: [{ id: "a b" }]), backup.merge(dolar: "5"),
        backup.merge(perguntas: [{ id: "p0", diag: "outro", criterio: "a", texto: "b" }]),
        with_holding(classe: "ouro"), with_holding(nome: nil), with_holding(qtd: -1), with_holding(resp: []),
        backup.merge(ativos: [backup[:ativos].first, backup[:ativos].first.merge(id: "x9")]),
        backup.merge(historico: {}), backup.merge(historico: ["x"]), backup.merge(historico: [{ total: 1, data: "ontem", itens: [] }]),
        backup.merge(historico: [{ total: 1, data: "2026-13-45", itens: [item] }]),
        backup.merge(historico: [{ total: 1, data: "2026-11-05", itens: ["x"] }])
      ]

      files.each_with_index { |file, index| expect(restore(file)).to be(false), "file #{index} was taken" }
      expect(portfolio.reload.holdings.map(&:name)).to eq(["VELHA3"])
      expect(portfolio.questions.count).to eq(17)
    end
  end
end
