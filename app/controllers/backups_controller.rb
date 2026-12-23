# frozen_string_literal: true

class BackupsController < ApplicationController
  def new
  end

  def create
    if params[:file].respond_to?(:read) && current_portfolio.restore_backup(params[:file].read)
      redirect_to root_path, notice: t(".created"), status: :see_other
    else
      flash.now[:alert] = t(".invalid")
      render :new, status: :unprocessable_content
    end
  end
end
