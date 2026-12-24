# frozen_string_literal: true

# How many proposals were accepted without a change, by the month they were confirmed in.
class Entry::Accuracy
  # The guesses of the AI are told apart from the rest.
  GROUPS = %w[certain suggested guess].freeze
  MONTHS = 12

  Score = Data.define(:accepted, :total) do
    def percent = accepted * 100 / total
  end

  # The scores of each month by group, the newest first. A group with no proposal in a month isn't there.
  def self.by_month
    rows = Entry.where(confirmed_at: MONTHS.months.ago.beginning_of_month..).where.not(proposed_category_id: nil).
      pluck(:confirmed_at, :proposed_group, :proposed_category_id, :category_id)

    rows.group_by { |confirmed_at, *| confirmed_at.to_date.beginning_of_month }.sort.reverse.to_h.transform_values do |month|
      month.group_by { |_, group, *| group == "new" ? "guess" : group }.transform_values do |proposals|
        Score.new(proposals.count { |_, _, proposed, chosen| proposed == chosen }, proposals.size)
      end
    end
  end
end
