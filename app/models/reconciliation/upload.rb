# frozen_string_literal: true

# The file of a bill or a statement, in PDF, OFX or CSV, and the account it is of.
class Reconciliation::Upload
  include ActiveModel::Model

  # `columns` has the ones that may be the amount, when the file leaves a doubt. It comes back in `file_token`.
  attr_accessor :account_id, :password, :amount_column, :file_token
  attr_reader :file, :columns, :reconciliation

  validates :file, presence: true, unless: :data
  validates :account, presence: true

  def self.verifier = Rails.application.message_verifier(:reconciliation)

  def file=(upload)
    @file = upload if upload.respond_to?(:read)
  end

  # A connected bank already says everything.
  def account = @account ||= Account.unconnected.find_by(id: account_id)

  # Whether the file could be read, and so there is a reconciliation.
  def run
    return false unless valid?

    rows = read or return false
    return failed(:empty) if rows.empty?

    @reconciliation = Reconciliation.new(account, rows, unread_total: (total(rows) if @pdf && account.card? && !complete?(rows)))
    true
  rescue Reconciliation::Csv::Doubt => doubt
    @columns = doubt.columns
    @file_token = self.class.verifier.generate(Ofx.decode(data), purpose: :file, expires_in: 1.hour)
    false
  rescue Ofx::Unreadable then failed(:unreadable)
  rescue Reconciliation::Unreadable => error
    error.message == "password" ? failed(:wrong, on: :password) : failed(error.message.to_sym)
  end

  private

  def failed(reason, on: :file, **)
    errors.add(on, reason, **)
    false
  end

  def data = @data ||= file ? file.read.b : self.class.verifier.verified(file_token.to_s, purpose: :file)

  def read
    return statement if data.match?(/<OFX>/i)

    rows = if data.byteslice(0, 1024).include?("%PDF-")
             (@pdf = Reconciliation::Pdf.new(data, card: account.card?, password:)).entries
           else
             Reconciliation::Csv.new(data, amount_column:).entries
           end
    account.card? ? as_bill(rows) : rows
  end

  def statement
    statement = Ofx::Statement.new(data)
    reason, details = statement.refusal(account)
    return failed(reason, **details.to_h) if reason

    account.card? ? with_installments(statement.entries) : statement.entries
  end

  # Most of a bill is what was bought, whichever sign the bank gives it. What was paid comes in, even with no sign.
  def as_bill(rows)
    bought = rows.count(&:inflow?) * 2 >= rows.size ? -1 : 1
    rows.each do |row|
      row.amount_cents *= bought
      row.amount_cents = row.amount_cents.abs if row.name_key.match?(/\A(?:pagamento|pagto|pgto)/)
    end
    rows = with_installments(rows)
    @pdf ? without_next_bills(rows) : rows
  end

  def with_installments(rows)
    rows.each do |row|
      next if row.inflow?

      installment, installments, description = Reconciliation::Written.installment(row.description)
      row.assign_attributes(installment:, installments:, description: description.presence || row.description) if installment
    end
  end

  # A bill in PDF also lists the installments that are still to come.
  def without_next_bills(rows)
    rows.group_by { [it.occurred_on, it.name_key, it.amount_cents, it.installments] }.values.flat_map do |same|
      same.select { it.installment == same.filter_map(&:installment).min }
    end
  end

  def total(rows) = -rows.reject { it.inflow? && it.name_key.include?("pagamento") }.sum(&:amount_cents)

  # With or without what was given back.
  def complete?(rows) = [total(rows), rows.reject(&:inflow?).sum(&:amount_cents)].any? { @pdf.adds_up_to?(it) }
end
