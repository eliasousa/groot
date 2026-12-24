# frozen_string_literal: true

# The category here for each one there, made when it doesn't exist.
class Organizze::Categories
  # What Organizze has as ordinary categories, and here count nowhere.
  INTERNAL = {
    "transferencia interna" => "transfer", "transferencias" => "transfer",
    "fatura de cartao" => "bill_payment", "pagamento de fatura" => "bill_payment"
  }.freeze

  def initialize(data, transactions)
    @data = data.index_by { it["id"] }
    @transactions = transactions
    @made = {}
  end

  def of(transaction)
    return Category.transfer if transaction["oposite_transaction_id"]
    return Category.bill_payment if transaction["paid_credit_card_id"]

    make(transaction["category_id"]) if @data.key?(transaction["category_id"])
  end

  private

  def make(id)
    @made[id] ||= begin
      data = @data[id]
      key = INTERNAL[I18n.transliterate(data["name"]).squish.downcase]
      if key then Category.keyed(key)
      else
        scope = { kind: kind_of(data), parent: (make(data["parent_id"]) if @data.key?(data["parent_id"])) }
        Category.active.named(data["name"], **scope) || Category.create!(name: data["name"], **scope)
      end
    end
  end

  # What it was used for more, together with its parent and the parent's other subcategories.
  def kind_of(data)
    principal = data["parent_id"] || data["id"]
    @kinds ||= @transactions.group_by { @data.dig(it["category_id"], "parent_id") || it["category_id"] }.
      transform_values { |used| used.count { it["amount_cents"].positive? } * 2 > used.size ? "income" : "expense" }
    @kinds.fetch(principal, "expense")
  end
end
