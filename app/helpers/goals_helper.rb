# frozen_string_literal: true

module GoalsHelper
  def goals_total(portfolio) = percents_total(portfolio.goals_total)

  # The same three sentences the page's script writes while percentages are typed.
  def percents_total(total)
    name = if total == 100 then :done else total < 100 ? :missing : :extra end
    t(name, scope: "goals.show.total", total:, points: (100 - total).abs)
  end
end
