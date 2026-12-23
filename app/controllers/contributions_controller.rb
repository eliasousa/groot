# frozen_string_literal: true

class ContributionsController < ApplicationController
  # The form, and under it what to buy once there is an amount. Asking is a GET, because it changes nothing.
  def new
    @portfolio = current_portfolio
    return @contribution = Contribution.new unless params.key?(:contribution)

    @portfolio.update_prices if @portfolio.prices_stale?
    @contribution = @portfolio.contributions.new(contribution_params)
    @contribution.suggest if @portfolio.goals_set? && @contribution.valid?
  end

  private

  def contribution_params
    params.expect(contribution: %i[amount mode accept_empty])
  end
end
