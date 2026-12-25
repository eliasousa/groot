# frozen_string_literal: true

# Brings what a bank has. Everything is read before anything is written, so a failure halfway changes nothing.
class BankConnection::Sync
  # How long what the bank stopped showing waits before it counts as gone: around the closing of a bill, a purchase may
  # disappear for some days and come back with another id.
  GONE_AFTER = 3.days

  def initialize(connection, item)
    @connection = connection
    @item = item
    @pluggy = connection.bank_access.pluggy
  end

  def run
    feeds = @pluggy.accounts(@connection.item_id).map { read(it) }

    # Someone else's sync may be running: the ids are compared inside the transaction, which waits for its turn.
    ActiveRecord::Base.transaction { feeds.each { save(*it) } }
  end

  private

  def read(data)
    card = data["type"] == "CREDIT"
    [data, @pluggy.transactions(data["id"]), card ? @pluggy.bills(data["id"]) : []]
  end

  def save(data, transactions, bills)
    rows = transactions.map { Pluggy::Transaction.new(it).entry }
    account = find_account(data, rows)
    return if account.new_record? && never_used?(data, rows, bills)

    account.review_since ||= Date.current.beginning_of_month
    account.update!(
      bank_connection: @connection, external_id: data["id"], last4: data["number"].to_s[/\w{4}\z/],
      name: account_name(account, data), balance_cents: Pluggy.cents(data["balance"]),
      due_on: Pluggy.date(data.dig("creditData", "balanceDueDate"))
    )
    save_bills(account, bills)
    save_entries(account, rows, transactions)
  end

  # An account that was here before, from Organizze, from files or from a connection that was removed, is the same one if
  # it has the same entries.
  def find_account(data, rows)
    kind = data["type"] == "CREDIT" ? "card" : "checking"
    Account.find_by(external_id: data["id"]) ||
      Account.unconnected.where(kind:).most_alike(rows) ||
      Account.new(kind:)
  end

  # A card that only exists, as the one that comes with an account. It is brought when there is something in it.
  def never_used?(data, rows, bills)
    data["type"] == "CREDIT" && rows.empty? && [data["balance"], *bills.pluck("totalAmount")].all? { Pluggy.cents(it).zero? }
  end

  def account_name(account, data)
    account.name.presence || [data["marketingName"].presence || data["name"], @item.dig("connector", "name")].compact.first
  end

  def save_bills(account, bills)
    bills.each do |bill|
      account.bills.find_or_initialize_by(external_id: bill["id"]).
        update!(due_on: Pluggy.date(bill["dueDate"]), total_cents: Pluggy.cents(bill["totalAmount"]))
    end
  end

  def save_entries(account, rows, transactions)
    bill_ids = account.bills.pluck(:external_id, :id).to_h
    rows.zip(transactions) { |row, data| row.bill_id = bill_ids[data.dig("creditCardMetadata", "billId")] }

    existing = account.entries.to_a
    matches = Entry::Matcher.new(existing, rows).matches
    rows.each { |row| (matches[row] || account.entries.new).receive(row) }
    mark_missing(existing - matches.values, rows)
  end

  # A bank that shows nothing at all lost its authorization, or is having a bad day: nothing is gone because of that.
  def mark_missing(unmatched, rows)
    oldest = rows.map(&:occurred_on).min or return

    unmatched.each do |entry|
      entry.update!(missing_since: Time.current) if entry.external_id && !entry.missing_since && entry.occurred_on > oldest
    end
  end
end
