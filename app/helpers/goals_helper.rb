# frozen_string_literal: true

module GoalsHelper
  # The same three sentences the page's script writes while the goals are typed.
  def goals_total(portfolio)
    total = portfolio.goals_total
    name = if total == 100 then :done else total < 100 ? :missing : :extra end
    t(name, scope: "goals.show.total", total:, points: (100 - total).abs)
  end
end
