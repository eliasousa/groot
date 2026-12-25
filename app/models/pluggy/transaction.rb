# frozen_string_literal: true

# One transaction as Pluggy sends it, turned into an entry that isn't saved.
class Pluggy::Transaction
  # Nubank writes "Transferência enviada pelo Pix|Fulano". Only who it was tells one from another, and the amount already
  # says which way it went.
  TRANSFER_PREFIX = /\ATransferência [^|]*\|(?=.*\S)/i

  def initialize(data)
    @data = data
    @card = data["creditCardMetadata"] || {}
  end

  def entry
    Entry.new(
      external_id: @data["id"], provider_id: @data["providerId"], description:, amount_cents:, occurred_on:, purchased_on:,
      counted_on:, installment:, installments:, card_last4: @card["cardNumber"].to_s[/\w{4}\z/],
      bill_month:,
      operation_type: @data["operationType"]
    )
  end

  private

  def description
    text = @data["description"].presence || @data["descriptionRaw"].presence || I18n.t("entries.no_description")
    text.sub(TRANSFER_PREFIX, "")
  end

  # The sign of the amount means one thing in accounts and another in cards, so the type decides.
  def amount_cents
    cents = Pluggy.cents(@data["amountInAccountCurrency"] || @data["amount"]).abs
    @data["type"] == "CREDIT" ? cents : -cents
  end

  def occurred_on = Pluggy.date(@data["date"])

  def purchased_on = Pluggy.date(@card["purchaseDate"])

  def installment = (@card["installmentNumber"] if installments)

  def installments = (@card["totalInstallments"] if @card["totalInstallments"].to_i > 1)

  def bill_month = (Date.strptime(@card["billForecastDate"], "%Y-%m") if @card["billForecastDate"].present?)

  # Each installment counts in its own month. Some banks date them all on the day of the purchase, and others repeat the
  # date of the installment as if it were the purchase: then its month would come after its bill.
  def counted_on
    return occurred_on unless installment.to_i > 1 && purchased_on == occurred_on

    month = occurred_on + (installment - 1).months
    bill_month && month.beginning_of_month > bill_month ? occurred_on : month
  end
end
