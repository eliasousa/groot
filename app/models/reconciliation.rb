# frozen_string_literal: true

# What doesn't match between an account and the file its bank gives ("conferir"). It is for who types the entries:
# nothing changes until they say what to adjust, and the file isn't kept.
class Reconciliation
  # The message is the reason, as the errors of the upload call it.
  class Unreadable < StandardError; end

  # How far apart what was typed with another amount may be, in days and in percent of the amount.
  DAYS = 3
  PERCENT = 20
  # Too common in a statement to say that two entries are the same.
  COMMON = %w[pix ted doc enviado enviada recebido recebida transferencia compra pagamento cartao debito credito loja].freeze
  ROW = %w[description amount_cents occurred_on purchased_on installment installments ofx_id].freeze

  Difference = Data.define(:row, :entry)
  Adjusted = Data.define(:launched, :total)

  attr_reader :account, :rows, :unread_total

  # The one a page was showing, compared again with what there is now.
  def self.resume(token)
    data = Upload.verifier.verified(token, purpose: :rows) or return
    account = Account.unconnected.find_by(id: data["account"]) or return
    new(account, data["rows"].map { Entry.new(it) })
  end

  # `unread_total` is what the file seems to add up to, when it doesn't say the same.
  def initialize(account, rows, unread_total: nil)
    @account = account
    @rows = rows
    @unread_total = unread_total
    move_installments
  end

  def token = Upload.verifier.generate({ account: account.id, rows: rows.map { it.attributes.slice(*ROW) } }, purpose: :rows, expires_in: 1.day)

  # It doesn't begin in an installment, which may have the day of the purchase, months before.
  def period
    @period ||= (rows.reject { it.installment.to_i > 1 }.presence || rows).map(&:occurred_on).min..rows.map(&:occurred_on).max
  end

  def matched_count = matches.size

  def missing = @missing ||= unmatched - different.map(&:row)

  # The ones that are only alike when nothing else is.
  def different
    @different ||= begin
      pairs = unmatched.product(unknown.select(&:manual?)).select { |row, entry| alike?(row, entry) }
      rows, entries = pairs.map(&:first).tally, pairs.map(&:last).tally
      pairs.select { |row, entry| rows[row] == 1 && entries[entry] == 1 }.map { Difference.new(*it) }
    end
  end

  # What the file doesn't have, in the days it is about.
  def extra = @extra ||= (unknown - different.map(&:entry)).select { period.cover?(it.occurred_on) }.sort_by(&:occurred_on)

  def none? = missing.empty? && different.empty? && extra.empty?

  # A purchase close to the day a bill closes may be in the one before or after it.
  def in_another_bill?(entry)
    account.card? && [entry.occurred_on - period.begin, period.end - entry.occurred_on].min < DAYS
  end

  # Names a row in the form, whatever was adjusted in the meantime.
  def key(row) = rows.index(row).to_s

  # Takes the keys of the rows to launch and to copy the amount from, and the ids of the entries to remove.
  def adjust(missing: [], different: [], extra: [])
    launched = self.missing.select { missing.include?(key(it)) }
    corrected = self.different.select { different.include?(key(it.row)) }
    removed = self.extra.select { it.manual? && extra.include?(it.id.to_s) }

    Entry.transaction do
      launched.each { it.update!(account:, ofx_id: nil, counted_on: it.occurred_on) }
      corrected.each { |pair| pair.entry.update!(pair.row.attributes.slice("amount_cents", "installment", "installments").compact) }
      removed.each(&:destroy!)
      account.update!(review_since: [account.review_since, *launched.map(&:occurred_on)].compact.min) if launched.any?
    end
    Adjusted.new(launched.size, launched.size + corrected.size + removed.size)
  end

  private

  # Each installment counts in its month, as what comes from a bank does.
  def move_installments
    rows.each do |row|
      next unless row.installment.to_i > 1 && row.occurred_on < period.begin

      row.assign_attributes(purchased_on: row.occurred_on, occurred_on: row.occurred_on + (row.installment - 1).months)
    end
    # Always in the same order, because it is what names them in the form.
    @rows = rows.sort_by.with_index { |row, index| [row.occurred_on, index] }
  end

  # As far as the matcher looks.
  def entries
    days = Entry::Matcher::CROSSING_DAYS
    @entries ||= account.entries.present_in_bank.where(occurred_on: (period.begin - days)..(period.end + days)).to_a
  end

  def matches = @matches ||= Entry::Matcher.new(entries, rows).matches

  def unmatched = rows - matches.keys

  def unknown = entries - matches.values

  def alike?(row, entry)
    return false if row.inflow? != entry.inflow? || (row.occurred_on - entry.occurred_on).abs > DAYS

    # The whole purchase, typed at once, instead of its installment.
    whole = row.installments && (entry.amount_cents - (row.amount_cents * row.installments)).abs < row.installments
    whole || words(row).intersect?(words(entry)) || (row.amount_cents - entry.amount_cents).abs * 100 <= entry.amount_cents.abs * PERCENT
  end

  def words(entry) = I18n.transliterate(entry.description).downcase.scan(/[a-z]{3,}/) - COMMON
end
