# frozen_string_literal: true

# What a contribution buys of a holding. It keeps the name and the class, so the history outlives the holding.
class Purchase < ApplicationRecord
  belongs_to :contribution
  belongs_to :holding, optional: true

  def asset_class
    AssetClass.find(asset_class_key)
  end
end
