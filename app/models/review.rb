# frozen_string_literal: true

# What waits for the owner, each with its proposal. The two ends of a transfer are one item.
class Review
  Item = Data.define(:entries, :proposal) do
    def entry = entries.first

    def pair? = entries.many?

    # Names the item in a form, and says which entries it confirms.
    def key = entries.map(&:id).join("-")
  end

  def entries
    @entries ||= Entry.to_review.includes(:account).newest_first.to_a
  end

  def items
    @items ||= (pairs + (entries - pairs.flat_map(&:entries)).map { Item.new([it], proposals[it]) }).
      sort_by { [-it.entry.counted_on.jd, -it.entry.id] }
  end

  def group(name) = items.select { it.proposal.group == name }

  def unknown = group("new").map(&:entry)

  # How many entries with no category are from before the bank was connected, and so aren't asked for.
  def older_count
    Entry.unconfirmed.present_in_bank.where(counted_on: ..Date.current.end_of_month).count - entries.size
  end

  # The proposal shown for an entry, by its id.
  def proposal_of(id)
    @by_id ||= items.flat_map { |item| item.entries.map { [it.id, item.proposal] } }.to_h
    @by_id[id]
  end

  private

  def proposals
    @proposals ||= Entry::Learning.new(entries).then { |learning| entries.index_with { learning.proposal_for(it) } }
  end

  def pairs
    @pairs ||= begin
      transfer = Category.transfer
      candidates = entries.reject { it.not_transfer || it.account.card? || known_as_other?(proposals[it], transfer) }
      Entry::Transfers.new(candidates).pairs.map do |pair|
        certain = pair.all? { proposals[it].certain? }
        Item.new(pair, Entry::Proposal.new(category: transfer, group: certain ? "certain" : "suggested", reason: :transfer))
      end
    end
  end

  # What is certain to be something else, such as the salary, isn't a transfer because of a coincidence.
  def known_as_other?(proposal, transfer)
    proposal.certain? && proposal.category != transfer || proposal.reason == :bill_payment
  end
end
