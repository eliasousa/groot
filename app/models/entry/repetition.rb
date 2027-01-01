# frozen_string_literal: true

# Writes the next one of what repeats when its day comes, from the last one there is: what the owner changes in it goes on
# to the next ones, and removing it ends them.
class Entry::Repetition
  def self.run
    due = Entry.where(repeats_on: ..Date.current)
    return unless due.exists?

    Entry.transaction do
      written = []
      while (entries = due.includes(:account).to_a).any?
        entries.each { written << new(it).write_next(written) }
      end
    end
  end

  # The same day of the next month or, in a month without that day, the last one.
  def self.next_day(date, day)
    date.next_month.then { it.change(day: [day, it.end_of_month.day].min) }
  end

  def initialize(entry)
    @entry = entry
    @day = entry.repeats_on
  end

  # What was `written` along with it is of another one that looks the same, and doesn't take its place.
  def write_next(written)
    following = already_there(written) || copy
    following.assign_attributes(category_id: @entry.category_id, confirmed_at: Time.current, learned_at: Time.current) unless following.confirmed?
    following.assign_attributes({ installment: copy.installment, installments: copy.installments }.compact)
    following.assign_attributes(repeat_day: @entry.repeat_day, repeats_on: self.class.next_day(@day, @entry.repeat_day)) unless last?
    @entry.update!(repeats_on: nil)
    following.tap(&:save!)
  end

  private

  def copy
    @copy ||= Entry.new(
      account: @entry.account, description: @entry.description, amount_cents: @entry.amount_cents, occurred_on: @day,
      counted_on: @day, installment: @entry.installment&.next, installments: @entry.installments
    )
  end

  # It may have come in a statement a few days early, or been typed before the other one repeated. One that repeats too is
  # the same only on the very day: the owner asked again for what was already going on.
  def already_there(written)
    days = Entry::Matcher::CROSSING_DAYS
    near = @entry.account.entries.where(occurred_on: (@day - days)..(@day + days)).
      reject { written.include?(it) || (it.repeats? && it.occurred_on != @day) }
    Entry::Matcher.new(near, [copy]).matches(loose: false)[copy]
  end

  def last? = copy.installment.present? && copy.installment >= copy.installments
end
