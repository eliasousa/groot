# frozen_string_literal: true

# What went in or out of an account or a card ("lançamento"). The amount is in cents, negative when it went out.
class Entry < ApplicationRecord
  BILL_PAYMENT = /(pagamento|pagto|pgto|pag).*(fatura|cartao)/

  # What comes from the bank, and is brought up to date with it. The rest is the owner's.
  FROM_BANK = %w[
    external_id provider_id bill_id description name_key amount_cents occurred_on counted_on card_last4 installment
    installments purchased_on bill_month operation_type ofx_id
  ].freeze

  # Who else knows this entry, each by an id of its own. What has none was typed by the owner.
  SOURCES = %w[external_id ofx_id organizze_id].freeze

  belongs_to :account
  belongs_to :bill, optional: true
  belongs_to :category, optional: true
  belongs_to :proposed_category, class_name: "Category", optional: true
  belongs_to :guessed_category, class_name: "Category", optional: true

  normalizes :description, with: -> { it.squish }
  validates :description, :occurred_on, :counted_on, presence: true

  scope :confirmed, -> { where.not(confirmed_at: nil) }
  scope :unconfirmed, -> { where(confirmed_at: nil) }
  scope :outflow, -> { where(amount_cents: ...0) }
  scope :inflow, -> { where(amount_cents: 0..) }
  scope :in_month, ->(month) { where(counted_on: month.all_month) }
  scope :newest_first, -> { order(counted_on: :desc, id: :desc) }
  # What the bank stopped showing for days, and so isn't coming back.
  scope :gone, -> { where(missing_since: ..BankConnection::Sync::GONE_AFTER.ago) }
  scope :manual, -> { where(SOURCES.index_with(nil)) }
  scope :present_in_bank, -> { where(missing_since: nil).or(where(missing_since: BankConnection::Sync::GONE_AFTER.ago..)) }
  # Installments to come wait for their month, and what is older than the connection isn't asked for.
  scope :to_review, lambda {
    unconfirmed.present_in_bank.where(counted_on: ..Date.current.end_of_month).
      joins(:account).where("entries.counted_on >= accounts.review_since")
  }

  # What two descriptions have in common when only numbers, punctuation, accents, spaces or capitals change.
  def self.name_key(description)
    I18n.transliterate(description.to_s).downcase.gsub(/[^a-z]/, "").presence || description.to_s.squish
  end

  # Takes the category chosen for each one, by the ids of the entries it is for.
  def self.confirm(choices)
    Confirmation.new(choices).save
  end

  # Asks the AI about what the app has never seen, if there is one to ask.
  def self.guess_new
    Guesser.new(Review.new.unknown).run if Guesser.available?
  end

  # Writes what repeats and whose day already came.
  def self.repeat_due
    Repetition.run
  end

  # By the name, however it is written, or by exactly what was typed, which may have numbers.
  def self.search(text)
    where("entries.name_key LIKE ? OR INSTR(LOWER(entries.description), LOWER(?)) > 0", "%#{sanitize_sql_like(name_key(text))}%", text.strip)
  end

  # What the name is known by goes along with it.
  def description=(value)
    super
    self.name_key = self.class.name_key(description)
  end

  def inflow? = amount_cents >= 0

  def confirmed? = confirmed_at.present?

  # Banks don't always give it a type of its own, so its name counts too, and so does what the owner said.
  def bill_payment?
    operation_type == "PAGAMENTO_FATURA" || name_key.match?(BILL_PAYMENT) ||
      (inflow? && account.card? && name_key.include?("pagamento")) ||
      (category_id.present? && category_id == Category.bill_payment.id)
  end

  def manual? = SOURCES.none? { self[it] }

  # Only the last one of a series does: the next comes from it.
  def repeats? = repeats_on.present?

  def gone? = missing_since.present? && missing_since <= BankConnection::Sync::GONE_AFTER.ago

  # Brings what the bank says now, keeping what the owner decided. Organizze doesn't know which card was used, so nothing
  # is replaced by a blank. A file knows less than the bank, so it changes nothing in what the bank brought. A connected
  # bank brings the next ones too, so what repeated here stops.
  def receive(row)
    return update!(ofx_id: row.ofx_id) if external_id && row.external_id.nil?

    assign_attributes(row.attributes.slice(*FROM_BANK).compact)
    self.missing_since = nil
    self.repeats_on = nil if row.external_id
    save!
  end
end
