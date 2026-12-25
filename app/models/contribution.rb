# frozen_string_literal: true

# Money to invest: how much, and what to buy with it. Once recorded, what it bought is in the portfolio.
class Contribution < ApplicationRecord
  belongs_to :portfolio
  has_many :purchases, dependent: :delete_all, inverse_of: :contribution

  attribute :amount, LocalizedDecimal.new(precision: 15, scale: 2)

  # The ids of the holdings to go without this time. It is part of the question, and isn't kept.
  attr_writer :left_out_ids

  has_secure_token

  validates :amount, presence: { if: -> { amount_before_type_cast.blank? } }, written_number: { positive: true }
  validates :token, uniqueness: true

  def self.verifier
    Rails.application.message_verifier(:suggestion)
  end

  # A suggestion as it was on the screen, or nil when the seal isn't one of ours.
  def self.unseal(seal)
    data = verifier.verified(seal)
    new(**data.except("purchases"), purchases: data["purchases"].map { Purchase.new(it) }) if data
  end

  # The suggestion on the screen in a form that comes back exactly as it went, whatever the prices do meanwhile.
  def seal
    self.class.verifier.generate(
      as_json(only: %i[token amount accept_empty]).merge(
        "purchases" => purchases.map { it.as_json(only: %i[holding_id asset_class_key name quantity cost]) }
      )
    )
  end

  def left_out
    portfolio.holdings.select { left_out_ids.include?(it.id) }
  end

  def left_out_ids = Array(@left_out_ids).map(&:to_i)

  # Why a holding can't receive a part of this one, or nil when it can.
  def blocked_by(holding)
    left_out_ids.include?(holding.id) ? :left_out : holding.blocked_by(accept_empty:)
  end

  # Works out what to buy, changing nothing in the portfolio.
  def suggest
    portfolio.load_scores
    @suggestion = Suggestion.new(self)
    self.purchases = @suggestion.purchases
  end

  def suggested? = @suggestion.present?

  def notices = @suggestion.notices

  def total
    purchases.sum(BigDecimal(0), &:cost)
  end

  def leftover
    amount - total
  end

  # The part each class will have of the portfolio once this is bought.
  def percentages_after
    portfolio.percentages_by_class(purchases.group_by(&:asset_class_key).transform_values { it.sum(&:cost) })
  end

  # Puts what was bought in the portfolio. The token lets it happen only once.
  def record
    removed = purchases.reject(&:holding).map(&:name)
    errors.add(:base, :holding_removed, names: removed.to_sentence) if removed.any?
    return false if removed.any? || invalid?

    transaction do
      save!
      purchases.each(&:apply)
    end
    true
  end

  # Takes back out what it put in the portfolio, and leaves the history. Only the last one can be undone.
  def undo
    bought = purchases.includes(:holding).to_a
    lacking = bought.reject(&:revertible?).map(&:name)
    errors.add(:base, :not_the_last) unless last?
    errors.add(:base, :holding_has_less, names: lacking.to_sentence) if lacking.any?
    return false if errors.any?

    transaction do
      bought.each(&:revert)
      destroy!
    end
    true
  end

  def last?
    portfolio.contributions.maximum(:id) == id
  end
end
