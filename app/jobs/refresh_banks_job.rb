# frozen_string_literal: true

class RefreshBanksJob < ApplicationJob
  def perform
    BankConnection.refresh_all
    Entry.guess_new
  end
end
