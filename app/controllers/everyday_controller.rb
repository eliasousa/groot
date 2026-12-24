# frozen_string_literal: true

# What every screen of the everyday part has in common.
class EverydayController < ApplicationController
  self.area = "everyday"

  before_action -> { Category.start }

  private

  # The month in the address, as "2026-12", or the current one.
  def month_param
    Date.strptime(params[:month].to_s, "%Y-%m")
  rescue Date::Error
    Date.current.beginning_of_month
  end

  # What the picker offers.
  def load_categories
    @categories = Category.active.principal.includes(:children).by_name.group_by(&:kind)
  end
end
