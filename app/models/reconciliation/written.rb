# frozen_string_literal: true

# How banks write days, amounts and installments.
module Reconciliation::Written
  MONTHS = %w[jan fev mar abr mai jun jul ago set out nov dez].freeze
  MONTH = /(?:jan(?:eiro)?|fev(?:ereiro)?|mar(?:[çc]o)?|abr(?:il)?|maio?|jun(?:ho)?|jul(?:ho)?|ago(?:sto)?|set(?:embro)?|out(?:ubro)?|nov(?:embro)?|dez(?:embro)?)\b\.?/i
  DAY = %r{\d{1,2}(?:/\d{1,2}(?:/(?:\d{4}|\d{2}))?|[\s/-]*(?:de\s+)?#{MONTH}(?:[\s/-]+(?:de\s+)?\d{4})?)}i
  SIGN = /[-+−–]/
  # What comes after an amount to say where the money went.
  MARK = /[-−–]|[CD]R?/i
  INSTALLMENT = %r{[\s(–-]*(?:parc(?:ela)?\.?\s*)?(?<!\d)(\d{1,3})\s*(?:/|de)\s*(\d{1,3})(?!\d)\)?}i

  # What has no year is the last one there was until `latest`.
  def self.day(text, latest: Date.current)
    first, month, last = text.scan(/\d+|[[:alpha:]]+/).reject { it.casecmp?("de") }
    first, last = last, first if first.size == 4
    month = MONTHS.index(I18n.transliterate(month).downcase.first(3))&.next || month.to_i
    years = last ? [last.size == 2 ? 2000 + last.to_i : last.to_i] : [latest.year, latest.year - 1]
    years.filter_map { Date.new(it, month, first.to_i) if Date.valid_date?(it, month, first.to_i) }.find { last || it <= latest }
  end

  # Whatever separates one or two digits at the end is where the cents begin.
  def self.cents(text)
    whole, cents = text[/\d[\d.,]*/].match(/\A(.*?)(?:[.,](\d{1,2}))?\z/).captures
    amount = (whole.delete(".,").to_i * 100) + cents.to_s.ljust(2, "0").to_i
    text.match?(/[-−–(D]/i) ? -amount : amount
  end

  # The number of an installment, how many there are and the description without them.
  def self.installment(description)
    found = description.match(INSTALLMENT) or return
    number, total = found.captures.map(&:to_i)
    [number, total, "#{found.pre_match} #{found.post_match}".squish] if total > 1 && number.between?(1, total)
  end
end
