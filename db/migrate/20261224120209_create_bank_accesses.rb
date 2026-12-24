# frozen_string_literal: true

class CreateBankAccesses < ActiveRecord::Migration[8.1]
  def change
    create_table :bank_accesses do |t|
      t.string :name, null: false
      t.string :client_id
      t.text :client_secret
      t.boolean :sample, null: false, default: false

      t.timestamps
    end
  end
end
