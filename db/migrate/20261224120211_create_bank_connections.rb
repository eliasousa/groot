# frozen_string_literal: true

class CreateBankConnections < ActiveRecord::Migration[8.1]
  def change
    create_table :bank_connections do |t|
      t.references :bank_access, null: false, foreign_key: true
      t.string :item_id, null: false, index: { unique: true }
      t.string :bank_name
      t.string :status
      t.datetime :bank_updated_at
      t.datetime :checked_at
      t.datetime :consent_expires_at

      t.timestamps
    end
  end
end
