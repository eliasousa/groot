# frozen_string_literal: true

# Finds which entry each incoming row already is, so nothing comes in twice.
class Entry::Matcher
  # A purchase and its posting may be some days apart.
  DAYS = 3

  # Two sources, such as Organizze and the bank, may date the same purchase further apart, and then the name has to be the
  # same.
  CROSSING_DAYS = 5

  def initialize(entries, rows)
    @entries = entries
    @rows = rows
  end

  # The entry of each row that has one. With `loose`, the same amount around the same day is enough when there is only
  # one candidate on each side: the description may have been changed in Organizze, or typed by the owner.
  def matches(loose: true)
    @matches = {}
    match_by(:external_id)
    match_by(:provider_id)
    match_by(:organizze_id)
    match_by(:ofx_id)
    match_alike
    [0, DAYS].each { match_only_ones(it) } if loose
    @matches
  end

  private

  def match_by(id)
    entries = left_entries.select(&id).index_by(&id)
    left_rows.each { |row| match(row, entries.delete(row.public_send(id))) }
  end

  # The bank may delete a purchase and write it again with another id, and Organizze has ids of its own.
  def match_alike
    entries = left_entries.group_by { [it.amount_cents, it.name_key] }
    left_rows.each do |row|
      candidates = entries.fetch([row.amount_cents, row.name_key], []).
        select { near?(it, row, days_between(it, row)) }
      entry = candidates.min_by { distance(it, row) }
      entries[[row.amount_cents, row.name_key]].delete(entry) if entry
      match(row, entry)
    end
  end

  def match_only_ones(days)
    entries = left_entries.group_by(&:amount_cents)
    rows = left_rows.group_by(&:amount_cents)
    left_rows.each do |row|
      candidates = entries.fetch(row.amount_cents, []).select { crossing?(it, row) && near?(it, row, days) }
      rivals = rows[row.amount_cents].count { |other| candidates.any? { near?(it, other, days) } }
      match(row, candidates.first) if candidates.one? && rivals == 1
    end
  end

  def match(row, entry)
    @matches[row] = entry if entry
  end

  def left_rows = @rows.reject { @matches.key?(it) }

  def left_entries = @entries - @matches.values

  # They came from different places, so one can't have the id of the other.
  def crossing?(entry, row) = Entry::SOURCES.none? { entry[it] && row[it] }

  # In two files of the same account a day doesn't change: the same purchase on the next one is another purchase.
  def days_between(entry, row)
    return CROSSING_DAYS if crossing?(entry, row)

    row.ofx_id ? 0 : DAYS
  end

  def near?(entry, row, days)
    distance(entry, row) <= days && (entry.installment.nil? || row.installment.nil? || entry.installment == row.installment)
  end

  def distance(entry, row) = (entry.occurred_on - row.occurred_on).abs
end
