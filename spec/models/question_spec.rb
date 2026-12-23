# frozen_string_literal: true

require "rails_helper"

RSpec.describe Question do
  let(:portfolio) { create(:portfolio) }

  it { is_expected.to validate_inclusion_of(:questionnaire).in_array(described_class::QUESTIONNAIRES) }

  it "starts with the eleven about stocks and the six about real estate, in order" do
    expect(portfolio.questions.group_by(&:questionnaire).transform_values { it.map(&:criterion) }).to match(
      "stocks" => start_with("ROE", "Crescimento").and(have_attributes(size: 11)),
      "real_estate" => %w[Localização Propriedades P/VP Dividendos Dependência Yield]
    )
  end

  it "comes back to the default ones with the answers they have, and without the ones added" do
    holding = create(:holding, portfolio:)
    edited, removed = portfolio.questions.first(2)
    added = portfolio.questions.create!(questionnaire: "stocks", criterion: "Minha", text: "É boa?")
    holding.update!(replies: { edited.id => "yes", added.id => "yes" })
    edited.update!(criterion: "Outro")
    removed.destroy!

    portfolio.restore_default_questions

    expect(portfolio.questions.first(2).map(&:criterion)).to eq(%w[ROE Crescimento])
    expect(portfolio.questions.count).to eq(17)
    expect(holding.reload.score).to eq(1)
  end

  it "takes its answers out of the scores when it is deleted" do
    holding = create(:holding, portfolio:)
    score_holding(holding, 11)

    portfolio.questions.first.destroy!

    expect(Holding.find(holding.id)).to have_attributes(score: 10, unanswered: 0)
  end
end
