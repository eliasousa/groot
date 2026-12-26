# frozen_string_literal: true

# Brings the categories and what was categorized with them, so the app starts knowing. What also came from the bank is
# found and stays one entry. Doing it again brings only what is new.
class Organizze::Import
  include ActiveModel::Model

  MONTHS = 24

  Option = Data.define(:key, :name, :kind, :archived)

  # `accounts` has the keys of what to bring. Without it nothing comes, and `options` says what there is to choose from.
  attr_accessor :email, :token, :accounts
  attr_reader :count, :options

  validates :email, :token, presence: true

  # Whether what was chosen came. If something failed, nothing did.
  def run
    return false unless valid?

    client = Organizze::Client.new(email.strip, token.strip)
    @options = options_from("checking", client.accounts) + options_from("card", client.credit_cards)
    return false unless accounts
    return failed(:nothing_chosen) if chosen.empty?

    read(client)
    ActiveRecord::Base.transaction { save }
    true
  rescue Organizze::Unauthorized then failed(:unauthorized)
  rescue Organizze::Unavailable => error
    Rails.logger.warn("Organizze not imported: #{error.message}")
    failed(:unavailable)
  end

  def chosen?(option)
    accounts ? accounts.include?(option.key) : !option.archived
  end

  private

  def options_from(kind, data)
    data.map { Option.new("#{kind}-#{it["id"]}", it["name"].presence || I18n.t("accounts.unnamed"), kind, it["archived"].present?) }
  end

  def chosen = options.select { chosen?(it) }.index_by(&:key)

  def failed(reason)
    errors.add(:base, reason)
    false
  end

  def read(client)
    keys = chosen.keys
    @transactions = (0...MONTHS).flat_map { client.transactions(Date.current.months_ago(it)) }.uniq { it["id"] }.
      select { keys.include?(key_of(it)) && !it["amount_cents"].zero? && !it["date"].to_date.future? }
    @categories = Organizze::Categories.new(client.categories, @transactions)
  end

  def key_of(transaction)
    transaction["credit_card_id"] ? "card-#{transaction["credit_card_id"]}" : "checking-#{transaction["account_id"]}"
  end

  def save
    @count = 0
    @taken = []
    @transactions.group_by { key_of(it) }.each { |key, transactions| save_account(chosen[key], transactions) }
    link_transfers
  end

  # Two accounts there are two here, even when the same amounts came into both on the same day.
  def save_account(option, transactions)
    rows = transactions.index_by { entry(it) }
    account = Account.where(kind: option.kind).where.not(id: @taken).most_alike(rows.keys)
    # What moved to another account there since the last time stays where it came in.
    moved = Entry.where(organizze_id: rows.keys.map(&:organizze_id)).where.not(account:).pluck(:organizze_id)
    rows.reject! { |row, _| moved.include?(row.organizze_id) }
    return if rows.empty?

    account ||= Account.create!(kind: option.kind, name: option.name)
    @taken << account.id
    matches = Entry::Matcher.new(account.entries.to_a, rows.keys).matches

    rows.each do |row, transaction|
      existing = matches[row]
      row.account = account
      existing&.organizze_id ||= row.organizze_id
      confirm(existing || row, transaction)
    end
  end

  # What was already confirmed here keeps its category.
  def confirm(entry, transaction)
    category = @categories.of(transaction)
    if category && !entry.confirmed?
      entry.assign_attributes(category:, confirmed_at: Time.current, learned_at: entry.occurred_on.in_time_zone)
      @count += 1
    end
    entry.save!
  end

  def entry(transaction)
    date = transaction["date"].to_date
    parts = transaction["total_installments"].to_i > 1
    Entry.new(
      organizze_id: transaction["id"], description: transaction["description"].presence || I18n.t("entries.no_description"),
      amount_cents: transaction["amount_cents"], occurred_on: date, counted_on: date,
      installment: (transaction["installment"] if parts), installments: (transaction["total_installments"] if parts)
    )
  end

  def link_transfers
    ends = @transactions.filter_map { [it["id"].to_s, it["oposite_transaction_id"].to_s] if it["oposite_transaction_id"] }
    entries = Entry.where(organizze_id: ends.flatten, category: Category.transfer, counterpart_id: nil).index_by(&:organizze_id)
    ends.each do |id, other_id|
      entry, other = entries.values_at(id, other_id)
      entry.update!(counterpart_id: other.id) if entry && other
    end
  end
end
