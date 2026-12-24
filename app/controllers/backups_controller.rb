# frozen_string_literal: true

class BackupsController < ApplicationController
  self.area = nil

  def show
    send_data Portfolio.backup, filename: "groot-#{Date.current}.json", type: "application/json"
  end

  def new
  end

  def create
    if params[:file].respond_to?(:read) && Portfolio.restore(params[:file].read)
      redirect_to root_path, notice: t(".created"), status: :see_other
    else
      flash.now[:alert] = t(".invalid")
      render :new, status: :unprocessable_content
    end
  end
end
