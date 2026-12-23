# frozen_string_literal: true

class PortfoliosController < ApplicationController
  def show
    @portfolio = current_portfolio
  end

  def update
    @portfolio = current_portfolio

    if @portfolio.update(portfolio_params)
      redirect_to root_path, notice: t(".updated"), status: :see_other
    else
      flash.now[:alert] = t(".not_updated")
      render :show, status: :unprocessable_content
    end
  end

  private

  def portfolio_params
    params.expect(portfolio: [:dollar_rate, holdings_attributes: [%i[id quantity price amount]]])
  end
end
