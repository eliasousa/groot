# frozen_string_literal: true

require "zlib"

# Everything in the app in one small file, to download and to put back: the rows of each table in JSON. They are written
# and read as the database has them, so they come back exactly as they were. The file isn't compressed because Chrome
# refuses to download anything but plain files from an address without HTTPS, such as the app's in a private network.
class Portfolio::Backup
  # Each one only refers to those before it.
  INVESTMENTS = [Portfolio, Question, Holding, Answer, Contribution, Purchase].freeze
  EVERYDAY = [
    BankAccess, BankConnection, Account, Bill, Category, Entry, BudgetPlan, BudgetShare, BudgetAdjustment,
    Payable, PayableSettlement
  ].freeze
  MODELS = [*INVESTMENTS, *EVERYDAY].freeze
  # They open the owner's bank data, so they never leave this machine.
  SECRETS = { BankAccess => %w[client_id client_secret] }.freeze
  GZIP = "\x1F\x8B".b

  class Invalid < StandardError; end

  def self.version = ActiveRecord::Base.connection_pool.migration_context.current_version

  def self.write
    tables = ActiveRecord::Base.transaction do
      MODELS.to_h { |model| [model.table_name, rows(model)] }
    end
    { app: "groot", version:, tables: }.to_json
  end

  def self.rows(model)
    model.lease_connection.select_all(model.unscoped.to_sql).map { it.except(*SECRETS[model]) }
  end
  private_class_method :rows

  def initialize(data)
    @data = data
  end

  # Whether the file was good, and so is now what the app has. If it wasn't, nothing changes.
  def restore
    tables = read
    # A file from before the everyday part has nothing to put in its place.
    models = EVERYDAY.any? { tables.key?(it.table_name.to_sym) } ? MODELS : INVESTMENTS
    ActiveRecord::Base.transaction do
      secrets = BankAccess.where.not(client_id: nil).to_a
      models.reverse_each(&:delete_all)
      models.each { |model| insert(model, tables.fetch(model.table_name.to_sym, [])) }
      raise Invalid unless Portfolio.one? && Portfolio.current.holdings.all?(&:valid?)

      keep(secrets)
    end
    true
  rescue Invalid, NoMatchingPatternError, JSON::ParserError, Zlib::Error, ActiveRecord::StatementInvalid
    false
  end

  private

  # The first backups were gzipped. A file from a newer app may have what this one would lose.
  def read
    json = @data.b.start_with?(GZIP) ? Zlib.gunzip(@data) : @data
    JSON.parse(json, symbolize_names: true) => { app: "groot", version: Integer => version, tables: Hash => tables }
    raise Invalid if version > self.class.version || !tables.values.flatten.all?(Hash)

    tables
  end

  # The credentials aren't in the file, but the ones this machine has go on working for the same people.
  def keep(accesses)
    accesses.each do |access|
      BankAccess.find_by(id: access.id, name: access.name)&.
        update_columns(client_id: access.client_id, client_secret: access.client_secret)
    end
  end

  # A column that no longer exists is left out, and one that didn't exist yet gets its default.
  def insert(model, rows)
    connection = model.lease_connection
    # Principal categories go before their subcategories.
    rows.sort_by { it[:parent_id] ? 1 : 0 }.each do |row|
      columns = row.keys.map(&:to_s) & model.column_names
      names = columns.map { connection.quote_column_name(it) }.join(", ")
      connection.exec_insert(
        "INSERT INTO #{model.quoted_table_name} (#{names}) VALUES (#{(["?"] * columns.size).join(", ")})",
        "Restore", row.values_at(*columns.map(&:to_sym))
      )
    end
  end
end
