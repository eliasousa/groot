# frozen_string_literal: true

class CreateEntries < ActiveRecord::Migration[8.1]
  def change
    create_table :entries do |t|
      t.references :account, null: false, foreign_key: true
      t.references :bill, foreign_key: { on_delete: :nullify }
      t.references :category, foreign_key: true
      t.string :external_id, index: { unique: true }
      t.string :provider_id
      t.string :organizze_id, index: { unique: true }

      t.string :description, null: false
      t.string :name_key, null: false
      t.integer :amount_cents, null: false
      t.date :occurred_on, null: false
      t.date :counted_on, null: false, index: true
      t.string :card_last4
      t.integer :installment
      t.integer :installments
      t.date :purchased_on
      t.date :bill_month
      t.string :operation_type
      t.datetime :missing_since

      t.datetime :confirmed_at
      t.datetime :learned_at
      t.boolean :forgotten, null: false, default: false
      t.string :proposed_group
      t.references :proposed_category, foreign_key: { to_table: :categories }
      t.references :guessed_category, foreign_key: { to_table: :categories }
      t.datetime :guessed_at
      # The other end of a transfer. Without a foreign key, so a backup can bring the two back in any order.
      t.integer :counterpart_id
      t.boolean :not_transfer, null: false, default: false

      t.timestamps

      t.index %i[name_key confirmed_at]
      t.index %i[card_last4 confirmed_at]
    end
  end
end
