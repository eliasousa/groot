# frozen_string_literal: true

class RemoveConsentExpiresAtFromBankConnections < ActiveRecord::Migration[8.1]
  # SQLite ignores PRAGMA foreign_keys = OFF inside a transaction, so recreating the table would nullify accounts.bank_connection_id.
  disable_ddl_transaction!

  def change
    remove_column :bank_connections, :consent_expires_at, :datetime
  end
end
