# frozen_string_literal: true

class ContributionsController < ApplicationController
  def index
    @contributions = current_portfolio.contributions.includes(:purchases).order(created_at: :desc, id: :desc)
  end

  # The form, and under it what to buy once there is an amount. Asking is a GET, because it changes nothing.
  def new
    @portfolio = current_portfolio
    return @contribution = Contribution.new unless params.key?(:contribution)

    @portfolio.update_prices if @portfolio.prices_stale?
    @contribution = @portfolio.contributions.new(contribution_params)
    @contribution.suggest if @portfolio.goals_set? && @contribution.valid?
  end

  def create
    contribution = current_portfolio.contributions.unseal(params.expect(:seal))
    return redirect_to new_contribution_path, alert: t(".unreadable"), status: :see_other unless contribution

    redirect_to contributions_path, **outcome(contribution, contribution.record, t(".created")), status: :see_other
  end

  def destroy
    contribution = current_portfolio.contributions.find(params[:id])
    redirect_to contributions_path, **outcome(contribution, contribution.undo, t(".destroyed")), status: :see_other
  end

  private

  def outcome(contribution, done, notice)
    done ? { notice: } : { alert: contribution.errors.map { it.message.upcase_first }.join(" ") }
  end

  def contribution_params
    params.expect(contribution: [:amount, :accept_empty, { left_out_ids: [] }])
  end
end
