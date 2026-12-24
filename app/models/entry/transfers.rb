# frozen_string_literal: true

# Finds money that left one account and got to another: the same amount, some days apart at most.
class Entry::Transfers
  DAYS = 3

  def initialize(entries)
    @out, @in = entries.partition { !it.inflow? }
  end

  # Each one has the end where the money left first. The closest dates are paired first, and an entry is in one pair only.
  def pairs
    arrivals = @in.group_by(&:amount_cents)
    options = @out.flat_map do |out|
      arrivals.fetch(-out.amount_cents, []).
        select { it.account_id != out.account_id && days_between(out, it) <= DAYS }.map { [out, it] }
    end

    taken = Set.new
    options.sort_by { [days_between(*it), it.first.id, it.last.id] }.select do |pair|
      pair.none? { taken.include?(it) } && taken.merge(pair)
    end
  end

  private

  def days_between(one, other) = (one.occurred_on - other.occurred_on).abs
end
