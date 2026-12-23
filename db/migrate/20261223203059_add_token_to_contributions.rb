# frozen_string_literal: true

class AddTokenToContributions < ActiveRecord::Migration[8.1]
  def change
    add_column :contributions, :token, :string
    add_index :contributions, :token, unique: true
  end
end
