# frozen_string_literal: true

# Brings the entries of a statement into one account. What is already there, from another file, the bank, Organizze or
# typed by the owner, is found and stays one entry.
class Ofx::Import
  include ActiveModel::Model

  attr_accessor :account_id
  attr_reader :file, :count

  validates :file, :account, presence: true

  def file=(upload)
    @file = upload if upload.respond_to?(:read)
  end

  def account = @account ||= Account.find_by(id: account_id)

  # Whether it came. If something in the file is wrong, nothing did.
  def run
    return false unless valid?

    statement = Ofx::Statement.new(file.read)
    keys = statement.account_keys
    return failed(:many_accounts) if keys.many?
    return failed(:empty) if statement.entries.empty?

    other = Account.where.not(id: account.id).find_by(ofx_key: keys) if keys.any?
    return failed(:other_account, name: other.label) if other

    ActiveRecord::Base.transaction { save(statement.entries, keys.first) }
    true
  rescue Ofx::Unreadable then failed(:unreadable)
  end

  private

  def failed(reason, **)
    errors.add(:file, reason, **)
    false
  end

  def save(rows, key)
    matches = Entry::Matcher.new(account.entries.to_a, rows).matches
    rows.each { |row| (matches[row] || account.entries.new).receive(row) }
    @count = rows.size - matches.size

    account.ofx_key ||= key
    # Who chose the file wants to review all of it. A connected bank already has its own beginning.
    account.review_since = [account.review_since, rows.map(&:occurred_on).min].compact.min unless account.bank_connection_id
    account.save!
  end
end
