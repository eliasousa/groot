# frozen_string_literal: true

module WorkedExample
  HOLDINGS = [
    ["national_stocks", "ACAO3", "100", "40", 9], ["national_stocks", "BANCO4", "150", "30", 5],
    ["national_stocks", "RISCO3", "50", "12", -3], ["international_stocks", "TECH", "5", "200", 7],
    ["real_estate_funds", "LOGI11", "20", "150", 4], ["real_estate_funds", "SHOP11", "25", "100", 2],
    ["reits", "REIT", "6", "55", 4], ["crypto", "BTC", "0,004", "500.000", 5]
  ].freeze
  GOALS = {
    national_stocks_goal: 25, international_stocks_goal: 15, real_estate_funds_goal: 20, reits_goal: 5, crypto_goal: 5,
    fixed_income_goal: 30
  }.freeze

  # The portfolio docs/requirements.md uses to check the calculations.
  def create_worked_example(portfolio = create(:portfolio))
    portfolio.update!(dollar_rate: "5,40", **GOALS)
    HOLDINGS.each do |asset_class_key, name, quantity, price, score|
      score_holding(create(:holding, portfolio:, asset_class_key:, name:, quantity:, price:), score)
    end
    create(:holding, :fixed_income, portfolio:, name: "Tesouro", amount: "12.000", typed_score: 10)
    portfolio.reload
  end

  # Answers every question so that the points add up to the score.
  def score_holding(holding, score)
    return holding.update!(typed_score: score) unless holding.questionnaire

    questions = holding.questions
    good = (questions.size + score) / 2
    holding.update!(replies: questions.each_with_index.to_h { |question, index| [question.id, index < good ? "yes" : "no"] })
  end
end

RSpec.configure do |config|
  config.include WorkedExample
end
