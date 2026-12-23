# frozen_string_literal: true

# What a contribution buys of a holding. It keeps the name and the class, so the history outlives the holding.
class Purchase < ApplicationRecord
  belongs_to :contribution
  belongs_to :holding, optional: true

  def asset_class
    AssetClass.find(asset_class_key)
  end

  def apply
    holding.lock!.update!(held => holding.public_send(held) + bought)
  end

  # A holding no longer in the portfolio has nothing to give back.
  def revert
    holding&.lock!&.update!(held => holding.public_send(held) - bought)
  end

  def revertible?
    holding.nil? || holding.public_send(held) >= bought
  end

  private

  # Where the holding keeps how much of it there is.
  def held = asset_class.fixed_income? ? :amount : :quantity

  def bought = asset_class.fixed_income? ? cost : quantity
end
