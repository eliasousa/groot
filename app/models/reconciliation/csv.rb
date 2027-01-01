# frozen_string_literal: true

require "csv"

# Finds in any CSV the columns that matter, by what is in them and by what they are called.
class Reconciliation::Csv
  # More than one column may be the amount, and only the owner knows which.
  class Doubt < StandardError
    attr_reader :columns

    def initialize(columns)
      @columns = columns
      super()
    end
  end

  SEPARATORS = [";", ",", "\t", "|"].freeze
  DAY = %r{\A(?:\d{4}-\d{2}-\d{2}|\d{1,2}[.-]\d{1,2}[.-]\d{4}|#{Reconciliation::Written::DAY})(?:[T\s]+\d{1,2}:\d{2}.*)?\z}i
  AMOUNT = /\A\(?\s*#{Reconciliation::Written::SIGN}?\s*(?:R\$|BRL)?\s*#{Reconciliation::Written::SIGN}?\s*\d[\d.,]*\s*\)?\s*(?:#{Reconciliation::Written::MARK})?\z/i
  IS_AMOUNT = /valor|amount|value|cr[eé]dito|d[eé]bito|entrada|sa[ií]da/i
  ISNT_AMOUNT = /saldo|balance|cota[cç]|us\$|usd|d[oó]lar/i
  OUT = /\A(?:d|d[eé]bito|debit|sa[ií]da)\b/i
  DIRECTION = /\A(?:[cd]|cr[eé]dito|d[eé]bito|credit|debit|entrada|sa[ií]da)\z/i
  DESCRIPTIONS = [/descri/i, /title|estabelecimento|hist[oó]rico|lan[cç]amento|detalhe|memo|nome/i].freeze

  def initialize(data, amount_column: nil)
    @table = parse(Ofx.decode(data).delete_prefix("\uFEFF"))
    @chosen = amount_column.presence&.to_i
  end

  # Entries that aren't saved, as the file has them.
  def entries
    raise Reconciliation::Unreadable, :no_columns if rows.empty? || amounts.empty?
    raise Doubt, amounts.map { [it, [header(it), cells(it).find(&:present?)].compact_blank.join(" · ")] } if amounts.many? && !apart?

    rows.filter_map do |row|
      day, cents = Reconciliation::Written.day(row[days.first]), cents(row)
      Entry.new(description: describe(row), amount_cents: cents, occurred_on: day, counted_on: day) if day && !cents.zero?
    end
  end

  private

  # The separator is the one that makes the most of it a table.
  def parse(text)
    tables = SEPARATORS.filter_map do |separator|
      CSV.parse(text, col_sep: separator, liberal_parsing: true).map { |row| row.map { it.to_s.strip } }
    rescue CSV::MalformedCSVError
      nil
    end
    tables.max_by { |table| table.count(&:many?) * table.map(&:size).tally.max_by(&:last).to_a.first.to_i } || []
  end

  # Some banks write the account and the period first, and totals last.
  def rows
    @rows ||= @table.select { |row| row.any? { it.match?(DAY) } && row.any? { it.match?(AMOUNT) } }
  end

  def names = @names ||= @table.index(rows.first).then { it.positive? ? @table[it - 1] : [] }

  def header(column) = names[column].to_s

  def cells(column) = rows.map { it[column].to_s }

  def columns = @columns ||= (0...rows.map(&:size).max).select { |column| cells(column).any?(&:present?) }

  def all?(column, pattern) = cells(column).compact_blank.all?(pattern)

  def days = @days ||= columns.select { all?(it, DAY) }

  def amounts
    @amounts ||= (columns - days).select do |column|
      all?(column, AMOUNT) && !header(column).match?(ISNT_AMOUNT) &&
        (header(column).match?(IS_AMOUNT) || cells(column).any?(/[.,]\d{1,2}\D*\z/))
    end.then { |found| found.include?(@chosen) ? [@chosen] : found }
  end

  # One column for what came in and another for what went out: each row has only one of them.
  def apart?
    amounts.size == 2 && rows.all? { |row| amounts.one? { filled?(row[it]) } }
  end

  def filled?(cell) = cell.to_s.match?(/[1-9]/)

  def cents(row)
    column = amounts.find { filled?(row[it]) } or return 0
    cents = Reconciliation::Written.cents(row[column])
    return -cents.abs if header(column).match?(OUT) || (direction && row[direction].to_s.match?(OUT))

    cents
  end

  # Where it says "débito" or "crédito".
  def direction
    return @direction if defined?(@direction)

    @direction = (columns - days - amounts).find { all?(it, DIRECTION) }
  end

  def describe(row)
    part = row[installments].to_s[%r{\d+\s*(?:/|de)\s*\d+}] if installments
    [(row[description] if description).presence || I18n.t("entries.no_description"), part].compact.join(" ")
  end

  def installments = @installments ||= columns.find { header(it).match?(/\Aparcela/i) }

  # By the name or, when none says it, the one that has the most different things.
  def description
    @description ||= begin
      texts = (columns - days - amounts - [direction, installments]).reject { all?(it, AMOUNT) }
      DESCRIPTIONS.lazy.filter_map { |name| texts.find { header(it).match?(name) } }.first || texts.max_by { cells(it).uniq.size }
    end
  end
end
