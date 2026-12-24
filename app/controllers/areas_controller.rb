# frozen_string_literal: true

class AreasController < ApplicationController
  self.area = nil

  def show
    redirect_to current_area == "everyday" ? overview_path : portfolio_path
  end
end
