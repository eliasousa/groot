# frozen_string_literal: true

class PortfoliosController < ApplicationController
  def show
    @portfolio = current_portfolio
    @portfolio.load_scores
  end

  def update
    @portfolio = current_portfolio

    if @portfolio.update(portfolio_params)
      redirect_to portfolio_path, notice: t(".updated"), status: :see_other
    else
      flash.now[:alert] = t(".not_updated")
      @portfolio.load_scores
      render :show, status: :unprocessable_content
    end
  end

  private

  def portfolio_params
    params.expect(portfolio: [holdings_attributes: [%i[id quantity amount]]])
  end
end
