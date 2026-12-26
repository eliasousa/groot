# frozen_string_literal: true

class RemoveCounterpartIdFromEntries < ActiveRecord::Migration[8.1]
  def change
    remove_column :entries, :counterpart_id, :integer
  end
end
