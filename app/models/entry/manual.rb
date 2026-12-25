# frozen_string_literal: true

# An entry typed by the owner, as its form has it. The category is chosen in it, so it is already confirmed.
class Entry::Manual
  include ActiveModel::Model
  include ActiveModel::Attributes

  DIRECTIONS = %w[out in].freeze

  attribute :description, :string
  attribute :amount, LocalizedDecimal.new(precision: 15, scale: 2)
  attribute :direction, :string, default: "out"
  attribute :occurred_on, :date, default: -> { Date.current }
  attribute :account_id, :integer
  attribute :category_id, :integer

  attr_reader :entry

  validates :description, :occurred_on, :account, :category, presence: true
  validates :amount, presence: true, if: -> { amount_before_type_cast.blank? }
  validates :amount, written_number: { positive: true }
  validates :direction, inclusion: { in: DIRECTIONS }
  validate :not_to_come, if: :occurred_on
  validate :income_came_in, if: :category

  def self.of(entry)
    new(
      entry:, description: entry.description, amount: BigDecimal(entry.amount_cents.abs) / 100,
      direction: entry.inflow? ? "in" : "out", occurred_on: entry.occurred_on, account_id: entry.account_id,
      category_id: entry.category_id
    )
  end

  def initialize(attributes = {})
    @entry = attributes[:entry] || Entry.new
    super(attributes.except(:entry))
  end

  def amount_before_type_cast = @attributes["amount"].value_before_type_cast

  def account = Account.find_by(id: account_id)

  def category = Category.active.find_by(id: category_id)

  def save
    return false unless valid?

    Entry.transaction do
      entry.assign_attributes(description:, amount_cents:, occurred_on:, counted_on: occurred_on, account:)
      entry.assign_attributes(category:, confirmed_at: Time.current, learned_at: Time.current) if entry.new_record?
      entry.save!
      Entry.confirm([entry.id] => category_id)
    end
    true
  end

  private

  def amount_cents = (amount * 100).to_i * (direction == "in" ? 1 : -1)

  def not_to_come
    errors.add(:occurred_on, :to_come) if occurred_on.future?
  end

  def income_came_in
    errors.add(:category, :income) if category.income? && direction == "out"
  end
end
