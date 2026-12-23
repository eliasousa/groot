# frozen_string_literal: true

# Money to invest: how much, and what to buy with it.
class Contribution < ApplicationRecord
  MODES = %w[auvp proportional].freeze

  belongs_to :portfolio
  has_many :purchases, dependent: :delete_all, inverse_of: :contribution

  attribute :amount, LocalizedDecimal.new(precision: 15, scale: 2)

  validates :amount, presence: { if: -> { amount_before_type_cast.blank? } }, written_number: { positive: true }
  validates :mode, inclusion: { in: MODES }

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
end
