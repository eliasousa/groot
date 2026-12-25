# frozen_string_literal: true

class Holding < ApplicationRecord
  # PETR3 and PETR4, but not units, ETFs and BDRs, which end in two digits: the source mixes what a unit earns with what
  # each share in it does.
  SHARE = /\D\d\z/
  FUNDAMENTALS_LAST = 1.day

  belongs_to :portfolio
  has_many :answers, autosave: true, dependent: :delete_all
  has_many :purchases, dependent: :nullify

  attribute :quantity, LocalizedDecimal.new(precision: 18, scale: 8)
  attribute :price, LocalizedDecimal.new(precision: 18, scale: 8)
  attribute :manual_price, LocalizedDecimal.new(precision: 18, scale: 8)
  attribute :manual_fair_price, LocalizedDecimal.new(precision: 18, scale: 8)
  attribute :amount, LocalizedDecimal.new(precision: 15, scale: 2)

  normalizes :name, :institution, with: -> { it.squish }
  before_validation :upcase_ticker, :zero_what_was_left_blank
  before_update :forget_price, if: :name_changed?

  validates :asset_class_key, inclusion: { in: AssetClass::ALL.keys }
  validates :name, presence: true,
                   uniqueness: { scope: %i[portfolio_id asset_class_key institution], case_sensitive: false }
  validates :quantity, :amount, written_number: true
  validates :price, :manual_price, :manual_fair_price, written_number: { positive: true }
  validates :typed_score, numericality: { only_integer: true, in: -100..100 }, allow_nil: true

  delegate :fixed_income?, :in_dollars?, :fair_priced?, :questionnaire, to: :asset_class, allow_nil: true

  def asset_class
    AssetClass.find(asset_class_key)
  end

  def symbol
    asset_class.symbol_for(name)
  end

  # The price typed by hand stands in for the one fetched until it is cleared.
  def current_price
    manual_price || price
  end

  def never_quoted?
    !fixed_income? && price_updated_at.nil? && price_error.nil?
  end

  # Beside its fair price, for the classes that have one.
  def valuation
    Valuation.new(self) if fair_priced?
  end

  def fundamentals_stale?
    fair_priced? && name.match?(SHARE) && (fundamentals_updated_at.nil? || fundamentals_updated_at < FUNDAMENTALS_LAST.ago)
  end

  # In reais, or nil while something it depends on is unknown.
  def value
    return amount if fixed_income?

    quantity * price_in_reais if quantity && price_in_reais
  end

  def price_in_reais
    return current_price unless in_dollars?

    current_price * portfolio.dollar_rate if current_price && portfolio.dollar_rate
  end

  # What has to be typed for the holding to have a price in reais.
  def missing_for_price
    return if fixed_income? || price_in_reais

    current_price ? :dollar_rate : :price
  end

  # One point for each yes and one less for each no. A typed score stands in for the answers until it is cleared: ETFs
  # aren't what the questions are about.
  def score
    scored_by_answers? ? answers.sum(&:points) : typed_score.to_i
  end

  def scored?
    scored_by_answers? ? answers.any? : !typed_score.nil?
  end

  def scored_by_answers?
    questionnaire.present? && typed_score.nil?
  end

  def questions
    portfolio.questions.select { it.questionnaire == questionnaire }
  end

  def unanswered
    questions.size - answers.size
  end

  def answer_to(question)
    answers.find { it.question_id == question.id }
  end

  # The answers as a form sends them, "yes" or "no" by the question's id.
  def replies=(replies)
    replies.each do |question_id, reply|
      answer = answers.find { it.question_id == question_id.to_i } || answers.new(question_id:)
      answer.yes = reply == "yes"
    end
  end

  # Whether it has a part in the goal of its class.
  def contender?
    !paused? && score.positive?
  end

  # Why it can't receive a contribution, or nil when it can.
  def blocked_by(accept_empty: false)
    if paused? then :paused
    elsif !scored? then :not_scored
    elsif !score.positive? then :low_score
    elsif missing_for_price then missing_for_price
    elsif !fixed_income? && !accept_empty && !quantity&.positive? then :empty
    end
  end

  private

  def upcase_ticker
    self.name = name.upcase if name && !fixed_income?
  end

  # It was another ticker's.
  def forget_price
    assign_attributes(price: nil, price_updated_at: nil, price_error: nil,
                      earnings_per_share: nil, book_value_per_share: nil, fundamentals_updated_at: nil)
  end

  def zero_what_was_left_blank
    self.quantity = 0 if quantity_before_type_cast.blank?
    self.amount = 0 if amount_before_type_cast.blank?
  end
end
