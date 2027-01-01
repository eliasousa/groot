# frozen_string_literal: true

require "digest"

# What an OFX file says. The older version closes few of its tags and the newer one is XML, so each value is read from
# its tag until the line or the next tag, which works for both.
class Ofx::Statement
  LIST = %r{<BANKTRANLIST>.*?(?:</BANKTRANLIST>|\z)}mi
  TRANSACTION = %r{<STMTTRN>(.*?)(?=<STMTTRN>|</STMTTRN>|</BANKTRANLIST>|\z)}mi
  OWNER = %r{<(BANK|CC)ACCTFROM>(.*?)</\1ACCTFROM>}mi
  AMOUNT = /\A([+-]?)(\d[\d.,]*)\z/

  def initialize(data)
    @text = Ofx.decode(data)
    raise Ofx::Unreadable unless @text.match?(/<OFX>/i)
  end

  # Names each account in the file, without saying its number.
  def account_keys
    @text.gsub(LIST, "").scan(OWNER).map { |_, owner| [value(owner, "BANKID"), value(owner, "ACCTID")] }.uniq.
      map { Digest::SHA256.hexdigest(it.join("/")) }
  end

  # Entries that aren't saved. Some banks add lines with no amount, which are only messages.
  def entries
    @entries ||= @text.scan(TRANSACTION).map { |(data)| entry(data) }.reject { it.amount_cents.zero? }
  end

  # Why it can't be the statement of this account, as an error, if there is a reason.
  def refusal(account)
    return [:many_accounts] if account_keys.many?
    return [:empty] if entries.empty?

    other = Account.where.not(id: account.id).find_by(ofx_key: account_keys) if account_keys.any?
    [:other_account, { name: other.label }] if other
  end

  private

  def entry(data)
    day = date(value(data, "DTPOSTED"))
    Entry.new(description: description(data), amount_cents: cents(data), occurred_on: day, counted_on: day).tap do |entry|
      # Some banks give the same id to more than one transaction, so it isn't enough by itself.
      entry.ofx_id = [value(data, "FITID"), day.iso8601, entry.amount_cents, entry.name_key].join("/")
    end
  end

  # Some banks repeat one in the other, or say who it was in only one of them.
  def description(data)
    name, memo = value(data, "NAME"), value(data, "MEMO")
    text = if name.include?(memo) then name
           elsif memo.include?(name) then memo
           else "#{name} #{memo}"
           end
    text.presence || I18n.t("entries.no_description")
  end

  # What went out is negative, but some banks only say so in the type.
  def cents(data)
    sign, digits = value(data, "TRNAMT").delete(" ").match(AMOUNT)&.captures
    raise Ofx::Unreadable unless digits

    # Whichever comes last, the dot or the comma, is where the cents begin.
    *whole, last = digits.split(/[.,]/)
    cents = ((whole.any? ? "#{whole.join}.#{last}" : last).to_d * 100).round
    sign == "-" || value(data, "TRNTYPE").casecmp?("DEBIT") ? -cents : cents
  end

  # The day as the bank writes it, whatever the time zone it says.
  def date(text)
    Date.strptime(text[0, 8], "%Y%m%d")
  rescue Date::Error
    raise Ofx::Unreadable
  end

  def value(data, tag)
    CGI.unescapeHTML(data[/<#{tag}>([^<\r\n]*)/i, 1].to_s).squish
  end
end
