# frozen_string_literal: true

class RemoveModeFromContributions < ActiveRecord::Migration[8.1]
  def change
    remove_column :contributions, :mode, :string, null: false, default: "auvp"
  end
end
