# frozen_string_literal: true

class AddOfxToAccountsAndEntries < ActiveRecord::Migration[8.1]
  def change
    add_column :accounts, :ofx_key, :string
    add_column :entries, :ofx_id, :string
  end
end
