# frozen_string_literal: true

# What an entry is about. A subcategory counts in its parent, one level deep.
class Category < ApplicationRecord
  # Transfers and bill payments are neither spending nor income, so theirs count nowhere.
  KINDS = %w[expense income internal].freeze
  SYSTEM = { "salary" => "income", "transfer" => "internal", "bill_payment" => "internal" }.freeze

  belongs_to :parent, class_name: "Category", optional: true
  has_many :children, -> { by_name }, class_name: "Category", foreign_key: :parent_id, inverse_of: :parent, dependent: :destroy
  has_many :entries, dependent: :restrict_with_exception
  has_many :shares, class_name: "BudgetShare", dependent: :destroy

  enum :kind, KINDS.index_by(&:itself), validate: true

  normalizes :name, with: -> { it.squish }

  before_validation -> { self.kind = parent.kind }, if: :parent
  validates :name, presence: true
  validate :name_is_new, if: -> { name_changed? || archived_at_changed? }
  validate :parent_is_a_principal, if: :parent_id_changed?

  scope :active, -> { where(archived_at: nil) }
  scope :principal, -> { where(parent_id: nil) }
  scope :by_name, -> { order(Arel.sql("name COLLATE NOCASE")) }

  class << self
    # The ones the budget starts with, and the ones the app itself needs.
    def start
      return if BudgetPlan.exists?

      transaction do
        SYSTEM.each_key { keyed(it) }
        BudgetPlan.start
      end
    end

    def keyed(key)
      find_by(key:) || principal_named(I18n.t(key, scope: "categories.system"), SYSTEM.fetch(key)).tap { it.update!(key:) }
    end

    # The one there is, if the owner typed that name before the app needed it, or a new one.
    def principal_named(name, kind)
      active.principal.named(name, kind:) || new(name:, kind:)
    end

    def transfer = keyed("transfer")

    def bill_payment = keyed("bill_payment")

    def salary = keyed("salary")

    # Names are told apart as people read them, without accents or capitals.
    def named(name, **scope)
      where(scope).find { it.same_name?(name) }
    end
  end

  def same_name?(other)
    [name, other].map { I18n.transliterate(it.to_s.squish).downcase }.uniq.one?
  end

  def full_name
    parent ? "#{parent.name} › #{name}" : name
  end

  def system? = key.present?

  def archived? = archived_at.present?

  def principal = parent || self

  # Itself and what counts in it.
  def family_ids
    [id, *children.map(&:id)]
  end

  # Its subcategories go with it. What it was used for stays, and it is no longer proposed.
  def archive
    return errors.add(:base, :system) && false if system?
    return errors.add(:base, :in_budget) && false if BudgetPlan.current.percent_of(self).positive?

    transaction { [self, *children.active].each { it.update!(archived_at: Time.current) } }
  end

  def unarchive
    return errors.add(:base, :parent_archived) && false if parent&.archived?

    update(archived_at: nil)
  end

  private

  def name_is_new
    same = Category.active.where(kind:, parent_id:).where.not(id:)
    errors.add(:name, :taken) if !archived? && same.any? { it.same_name?(name) }
  end

  def parent_is_a_principal
    errors.add(:parent, :invalid) if parent.parent_id || parent.internal?
  end
end
