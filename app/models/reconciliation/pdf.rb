# frozen_string_literal: true

require "pdf-reader"

# Finds the entries of a bill or a statement in PDF, of any bank: what has a day, a description and an amount, in this
# order, is one.
#
# shortcut: only in the same line. A bank that writes the day once for several entries isn't read: when one shows up,
# carry the day from the line above.
class Reconciliation::Pdf
  AMOUNT = /(?:#{Reconciliation::Written::SIGN}\s*)?(?:R\$\s*)?(?:#{Reconciliation::Written::SIGN}\s*)?(?<!\d)\d{1,3}(?:\.?\d{3})*,\d{2}(?!\d)(?:\s?(?:#{Reconciliation::Written::MARK})(?=\s|\z))?/i
  # Another amount may come after the first, as what it was in dollars or the balance.
  ROW = %r{(?<![\d/])(?<day>#{Reconciliation::Written::DAY})(?![\d/])\s+(?<description>\S.*?)\s+(?<amounts>#{AMOUNT}(?:\s+(?:[A-Z]{2,3}\$?\s+)?#{AMOUNT})*)}i
  # What a bill adds up isn't something that was bought, nor are the days it goes from and to.
  SUMMARY = /\A(?:a|at[eé])\s+#{Reconciliation::Written::DAY}|\b(?:sub)?total (?:d[aeo]s?|desta|geral|a pagar)\b|\bsaldo\b|\blimite\b|\bvencimento\b|pagamento m[ií]nimo/i
  # The day it was posted, the final of the card, the currency or an empty column, around the description.
  AROUND = %r{\A(?:#{Reconciliation::Written::DAY}\s+)?(?:[•*·.x]{2,}[•*·.x\s]*\d{4}\s+)?|\s+(?:R\$|US\$|USD|[-–])\z}i

  def initialize(data, card:, password: nil)
    @card = card
    @text = PDF::Reader.new(StringIO.new(data), password: password.to_s).pages.map(&:text).join("\n")
  rescue PDF::Reader::EncryptedPDFError
    raise Reconciliation::Unreadable, :password
  rescue PDF::Reader::MalformedPDFError, PDF::Reader::UnsupportedFeatureError, PDF::Reader::InvalidPageError
    raise Reconciliation::Unreadable, :unreadable
  end

  # Entries that aren't saved, as the file has them.
  def entries
    @entries ||= begin
      # A statement with no sign at all doesn't say what came in.
      raise Reconciliation::Unreadable, :no_direction if !@card && found.any? && found.none? { it.last.match?(/[-−–+]|[CD]R?\z/i) }

      found.map do |day, description, amount|
        Entry.new(description:, amount_cents: Reconciliation::Written.cents(amount), occurred_on: day, counted_on: day)
      end
    end
  end

  # Whether the bill has this amount somewhere else than in its entries, as it does with what they add up to.
  def adds_up_to?(cents)
    printed = @text.scan(AMOUNT).map { Reconciliation::Written.cents(it).abs }.tally
    printed.fetch(cents.abs, 0) > entries.count { it.amount_cents.abs == cents.abs }
  end

  private

  def found
    @found ||= @text.lines.flat_map { |line| line.to_enum(:scan, ROW).map { Regexp.last_match } }.filter_map do |row|
      day = Reconciliation::Written.day(row[:day], latest:)
      description = row[:description].gsub(AROUND, "")
      [day, description, amount_of(row)] if day && description.match?(/[[:alpha:]]/) && !description.match?(SUMMARY)
    end
  end

  # In a bill the last one is in reais. In a statement it is the balance.
  def amount_of(row)
    amounts = row[:amounts].scan(AMOUNT)
    @card ? amounts.last : amounts.first
  end

  # A bill says the year only in a few days, such as when it is due, which come after what was bought.
  def latest
    @latest ||= @text.scan(Reconciliation::Written::DAY).grep(/\d{4}\z/).filter_map { Reconciliation::Written.day(it) }.
      select { it <= Date.current + 45 }.max || Date.current
  end
end
