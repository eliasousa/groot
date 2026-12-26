# frozen_string_literal: true

# Records the category the owner chose for some entries, new or already confirmed, and what the app learns from it.
class Entry::Confirmation
  # `choices` has the category id of each group of entry ids. The two ends of a transfer are a group.
  def initialize(choices)
    @choices = choices
  end

  # How many entries changed.
  def save
    Entry.transaction do
      @review = Review.new
      @changes = changes
      forget_what_was_wrong
      @changes.each { |entry, category| apply(entry, category) }
    end
    @changes.size
  end

  private

  def changes
    entries = Entry.where(id: @choices.keys.flatten).index_by(&:id)
    categories = Category.active.where(id: @choices.values).index_by(&:id)
    @choices.each_with_object({}) do |(ids, category_id), changes|
      category = categories[category_id] or next
      entries.values_at(*ids).compact.each { changes[it] = category if it.category_id != category.id }
    end
  end

  # When a certainty is corrected, what was known of that name goes, on every card. The corrections are what is left.
  def forget_what_was_wrong
    wrong = @changes.select { |entry, category| certainty_corrected?(entry, category) }.keys
    wrong.uniq { [it.name_key, it.inflow?] }.each do |entry|
      same_direction = entry.inflow? ? Entry.inflow : Entry.outflow
      same_direction.confirmed.where(name_key: entry.name_key).where.not(id: @changes.keys).
        update_all(forgotten: true, updated_at: Time.current)
    end
  end

  def certainty_corrected?(entry, category)
    if entry.confirmed?
      entry.proposed_group == "certain" && entry.category_id == entry.proposed_category_id
    else
      proposal = @review.proposal_of(entry.id)
      proposal&.certain? && proposal.category != category
    end
  end

  def apply(entry, category)
    unless entry.confirmed?
      proposal = @review.proposal_of(entry.id)
      entry.assign_attributes(confirmed_at: Time.current, proposed_group: proposal&.group, proposed_category: proposal&.category)
    end
    entry.update!(category:, learned_at: Time.current, forgotten: false)
  end
end
