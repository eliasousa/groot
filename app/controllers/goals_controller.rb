# frozen_string_literal: true

class GoalsController < ApplicationController
  def show
    @portfolio = current_portfolio
  end

  def update
    @portfolio = current_portfolio

    if @portfolio.update(goals_params)
      redirect_to portfolio_path, notice: t(".updated"), status: :see_other
    else
      render :show, status: :unprocessable_content
    end
  end

  private

  def goals_params
    params.expect(portfolio: Portfolio::GOALS)
  end
end
