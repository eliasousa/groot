# frozen_string_literal: true

class CreateAccounts < ActiveRecord::Migration[8.1]
  def change
    create_table :accounts do |t|
      t.references :bank_connection, foreign_key: { on_delete: :nullify }
      t.string :kind, null: false
      t.string :name, null: false
      t.string :last4
      t.string :external_id, index: { unique: true }
      t.integer :balance_cents
      t.date :due_on
      t.date :review_since

      t.timestamps
    end
  end
end
