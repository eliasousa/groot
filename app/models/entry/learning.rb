# frozen_string_literal: true

# Proposes categories from what was confirmed, in the order docs/requirements.md gives: the same name on the same card,
# the same name anywhere, and then the card. Everything is read at once, for all the entries it will be asked about.
class Entry::Learning
  CERTAIN_USES = 2
  CERTAIN_PERCENT = 90
  CARD_PURCHASES = 5
  CARD_PERCENT = 70
  BILL_PAYMENT = /(pagamento|pagto|pgto|pag).*(fatura|cartao)/

  Example = Data.define(:name_key, :inflow, :card_last4, :category_id, :forgotten)

  def initialize(entries)
    @categories = Category.active.index_by(&:id)
    @examples = examples(entries.map(&:name_key).uniq)
    @cards = cards(entries.filter_map(&:card_last4).uniq)
  end

  def proposal_for(entry)
    by_name(entry) || bill_payment(entry) || by_card(entry) || unknown(entry)
  end

  private

  # The most recent first.
  def examples(names)
    Entry.confirmed.where(name_key: names).order(learned_at: :desc, occurred_on: :desc, id: :desc).
      pluck(:name_key, Arel.sql("amount_cents >= 0"), :card_last4, :category_id, :forgotten).
      map { |name, inflow, *rest| Example.new(name, inflow == 1, *rest) }.
      group_by { [it.name_key, it.inflow] }
  end

  # How many purchases each card has in each category. The forgotten ones count: only their names were forgotten.
  def cards(finals)
    Entry.confirmed.outflow.where(card_last4: finals).joins(:category).where(categories: { kind: "expense" }).
      group(:card_last4, :category_id).count.
      each_with_object(Hash.new { |cards, final| cards[final] = {} }) { |((final, id), count), cards| cards[final][id] = count }
  end

  def by_name(entry)
    examples = @examples.fetch([entry.name_key, entry.inflow?], [])
    known = examples.select { !it.forgotten && @categories.key?(it.category_id) }
    on_card = known.select { entry.card_last4 && it.card_last4 == entry.card_last4 }

    if on_card.size >= 2 then most_used(on_card, :card_name, examples)
    elsif known.any? then most_used(known, :name, examples)
    end
  end

  def most_used(known, reason, examples)
    ids = known.map(&:category_id)
    # The first with the highest count is the most recent of them.
    id, uses = ids.tally.max_by { |id, count| [count, -ids.index(id)] }
    # After a certainty was corrected, only the same category every time makes a new one.
    needed = examples.any?(&:forgotten) ? 100 : CERTAIN_PERCENT
    certain = ids.size >= CERTAIN_USES && uses * 100 >= needed * ids.size
    Entry::Proposal.new(category: @categories[id], group: certain ? "certain" : "suggested", reason:, uses:, of: ids.size)
  end

  def bill_payment(entry)
    return unless entry.operation_type == "PAGAMENTO_FATURA" || entry.name_key.match?(BILL_PAYMENT) ||
      (entry.account.card? && entry.inflow? && entry.name_key.include?("pagamento"))

    Entry::Proposal.new(category: Category.bill_payment, group: "suggested", reason: :bill_payment)
  end

  def by_card(entry)
    return if entry.inflow? || entry.card_last4.nil?

    counts = @cards[entry.card_last4]
    of = counts.values.sum
    id, uses = counts.max_by(&:last)
    return unless of >= CARD_PURCHASES && uses * 100 >= CARD_PERCENT * of && @categories.key?(id)

    Entry::Proposal.new(category: @categories[id], group: "suggested", reason: :card, uses:, of:)
  end

  def unknown(entry)
    category = @categories[entry.guessed_category_id]
    Entry::Proposal.new(category:, group: "new", reason: category ? :guess : :none)
  end
end
