# frozen_string_literal: true

class HoldingsController < ApplicationController
  before_action :set_holding, only: %i[edit update destroy]

  def new
    @holding = current_portfolio.holdings.new(asset_class_key: params[:asset_class], quantity: nil, amount: nil)
  end

  def create
    @holding = current_portfolio.holdings.new(holding_params)

    if @holding.save
      redirect_to portfolio_path, notice: t(".created", name: @holding.name), status: :see_other
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @holding.update(holding_params.except(:asset_class_key))
      redirect_to portfolio_path, notice: t(".updated", name: @holding.name), status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @holding.destroy!
    redirect_to portfolio_path, notice: t(".destroyed", name: @holding.name), status: :see_other
  end

  private

  def set_holding
    @holding = current_portfolio.holdings.find(params[:id])
  end

  def holding_params
    params.expect(holding: [
      :asset_class_key, :name, :institution, :quantity, :manual_price, :manual_fair_price, :amount, :typed_score, :paused, { replies: {} }
    ])
  end
end
