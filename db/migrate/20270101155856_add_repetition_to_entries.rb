# frozen_string_literal: true

class AddRepetitionToEntries < ActiveRecord::Migration[8.1]
  def change
    add_column :entries, :repeats_on, :date
    add_index :entries, :repeats_on
    add_column :entries, :repeat_day, :integer
  end
end
