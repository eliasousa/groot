# frozen_string_literal: true

class PricesController < ApplicationController
  def update
    if current_portfolio.update_prices
      redirect_to root_path, notice: t(".updated"), status: :see_other
    else
      redirect_to root_path, alert: t(".unavailable"), status: :see_other
    end
  end
end
