# frozen_string_literal: true

class Portfolio < ApplicationRecord
  PRICES_LAST = 15.minutes
  GOALS = AssetClass.all.map(&:goal_name).freeze
  # Differences smaller than this, in percentage points, don't count.
  TOLERANCE = BigDecimal("0.005")

  has_many :holdings, -> { order(Arel.sql("name COLLATE NOCASE")) }, dependent: :destroy, inverse_of: :portfolio
  has_many :questions, -> { in_order }, dependent: :destroy, inverse_of: :portfolio
  has_many :contributions, dependent: :destroy, inverse_of: :portfolio
  accepts_nested_attributes_for :holdings

  attribute :dollar_rate, LocalizedDecimal.new(precision: 10, scale: 4)

  validates :dollar_rate, written_number: { positive: true }
  validates(*GOALS, numericality: { only_integer: true, in: 0..100 })
  validate :goals_add_up, if: -> { GOALS.any? { will_save_change_to_attribute?(it) } }

  after_create :restore_default_questions

  # The app has one user, so it has one portfolio.
  def self.current
    first || create!
  end

  # A file with everything in the app.
  def self.backup
    Backup.write
  end

  # Whether it was a good backup, which then takes the place of everything.
  def self.restore(data)
    Backup.new(data).restore
  end

  # Reads what `Portfolio::Import` takes, in JSON. Nothing is saved until it is told to.
  def import(json)
    Import.new(self, JSON.parse(json, decimal_class: BigDecimal))
  end

  # Whether the prices could be fetched.
  def update_prices
    PriceUpdate.new(self).run
  end

  def prices_stale?
    quoted = holdings.reject(&:fixed_income?)
    quoted.any? && (prices_checked_at.nil? || prices_checked_at < PRICES_LAST.ago || quoted.any?(&:never_quoted?))
  end

  def value
    value_of(holdings)
  end

  # What a class is worth. A holding without a known price is left out.
  def value_of(holdings)
    holdings.sum(BigDecimal(0)) { it.value || 0 }
  end

  def percentage_of(value)
    total = self.value
    total.zero? ? total : value / total * 100
  end

  # The default questions come back as they were, with the answers they have, and the ones added go.
  def restore_default_questions
    transaction do
      questions.where(default_number: nil).destroy_all
      questions.upsert_all(Question.defaults, unique_by: %i[portfolio_id default_number])
    end
    questions.reset
  end

  # Reads the answers of every holding at once, before their scores are asked for one by one.
  def load_scores
    ActiveRecord::Associations::Preloader.new(records: holdings.select(&:scored_by_answers?), associations: :answers).call
  end

  def goal_of(asset_class)
    public_send(asset_class.goal_name)
  end

  def goals_total
    GOALS.sum { public_send(it).to_i }
  end

  def goals_set?
    goals_total == 100
  end

  # The goal of the class, divided among its holdings in proportion to their scores.
  def ideal_percentage_of(holding)
    return BigDecimal(0) unless holding.contender?

    scores = holdings.select { it.asset_class_key == holding.asset_class_key && it.contender? }.sum(&:score)
    BigDecimal(goal_of(holding.asset_class)) * holding.score / scores
  end

  # Whether to buy more of a holding, wait, or leave it out. Unknown while there are no goals to compare with.
  def standing_of(holding)
    if holding.blocked_by then :out
    elsif goals_set?
      percentage_of(holding.value || 0) < ideal_percentage_of(holding) - TOLERANCE ? :buy : :wait
    end
  end

  # The part each class has of the portfolio, for the ones with holdings or a goal. `bought` adds to them, by key.
  def percentages_by_class(bought = {})
    values = AssetClass.all.index_with do |asset_class|
      value_of(holdings.select { it.asset_class_key == asset_class.key }) + bought.fetch(asset_class.key, 0)
    end
    total = values.values.sum

    values.select { |asset_class, value| value.positive? || goal_of(asset_class).to_i.positive? }.
      transform_values { total.zero? ? total : it / total * 100 }
  end

  # The classes that have holdings, in their fixed order.
  def holdings_by_class
    holdings.group_by(&:asset_class).sort_by { |asset_class, _| AssetClass.all.index(asset_class) }
  end

  private

  def goals_add_up
    errors.add(:base, :goals_total, total: goals_total) unless goals_set?
  end
end
