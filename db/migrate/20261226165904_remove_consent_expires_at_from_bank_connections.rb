# frozen_string_literal: true

class RemoveConsentExpiresAtFromBankConnections < ActiveRecord::Migration[8.1]
  def change
    remove_column :bank_connections, :consent_expires_at, :datetime
  end
end
