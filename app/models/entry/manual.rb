# frozen_string_literal: true

# An entry typed by the owner, as its form has it. The category is chosen in it, so it is already confirmed.
class Entry::Manual
  include ActiveModel::Model
  include ActiveModel::Attributes

  DIRECTIONS = %w[out in].freeze
  REPEATS = %w[no monthly installments].freeze
  INSTALLMENTS = 2..480

  attribute :description, :string
  attribute :amount, LocalizedDecimal.new(precision: 15, scale: 2)
  attribute :direction, :string, default: "out"
  attribute :occurred_on, :date, default: -> { Date.current }
  attribute :account_id, :integer
  attribute :category_id, :integer
  attribute :repeats, :string, default: "no"
  attribute :installment, :integer, default: 1
  attribute :installments, :integer

  attr_reader :entry

  validates :description, :occurred_on, :account, :category, presence: true
  validates :amount, presence: true, if: -> { amount_before_type_cast.blank? }
  validates :amount, written_number: { positive: true }
  validates :direction, inclusion: { in: DIRECTIONS }
  validates :repeats, inclusion: { in: REPEATS }
  validates :installments, inclusion: { in: INSTALLMENTS }, if: :in_installments?
  validates :installment, inclusion: { in: ->(manual) { 1..manual.installments } }, if: -> { in_installments? && INSTALLMENTS.cover?(installments) }
  validate :not_to_come, if: :occurred_on
  validate :not_long_ago, if: -> { occurred_on && repeats? }
  validate :income_came_in, if: :category

  def self.of(entry)
    new(
      entry:, description: entry.description, amount: BigDecimal(entry.amount_cents.abs) / 100,
      direction: entry.inflow? ? "in" : "out", occurred_on: entry.occurred_on, account_id: entry.account_id,
      category_id: entry.category_id, repeats: repeats_of(entry), installment: entry.installment || 1, installments: entry.installments
    )
  end

  def self.repeats_of(entry)
    return "no" unless entry.repeats?

    entry.installment ? "installments" : "monthly"
  end
  private_class_method :repeats_of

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
      repeat
      entry.save!
      Entry.confirm([entry.id] => category_id)
      Entry.repeat_due
    end
    true
  end

  private

  def amount_cents = (amount * 100).to_i * (direction == "in" ? 1 : -1)

  def repeats? = repeats != "no"

  def in_installments? = repeats == "installments"

  # What no longer repeats still is the installment it was.
  def repeat
    return entry.repeats_on = nil unless repeats?

    entry.assign_attributes(in_installments? ? { installment:, installments: } : { installment: nil, installments: nil })
    return entry.repeats_on = nil if in_installments? && installment == installments
    # In a short month it may not be on the day it repeats, which only changes along with the date.
    return if entry.repeats? && !entry.occurred_on_changed?

    entry.assign_attributes(repeat_day: occurred_on.day, repeats_on: Entry::Repetition.next_day(occurred_on, occurred_on.day))
  end

  def not_to_come
    errors.add(:occurred_on, repeats? ? :repeats_to_come : :to_come) if occurred_on.future?
  end

  # Every month since then is written at once, so a wrong year would bring hundreds.
  def not_long_ago
    errors.add(:occurred_on, :long_ago) if occurred_on < 1.year.ago.to_date
  end

  def income_came_in
    errors.add(:category, :income) if category.income? && direction == "out"
  end
end
