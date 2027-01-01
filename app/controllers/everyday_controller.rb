# frozen_string_literal: true

# What every screen of the everyday part has in common.
class EverydayController < ApplicationController
  self.area = "everyday"

  before_action -> { Category.start }
  before_action -> { Entry.repeat_due }

  private

  # The month in the address, as "2026-12", or the current one.
  def month_param
    Date.strptime(params[:month].to_s, "%Y-%m")
  rescue Date::Error
    Date.current.beginning_of_month
  end

  # Whether there is somewhere for the entries to come from.
  def started? = Account.exists? || BankConnection.exists?

  # Every entry is of an account, so without one that comes first.
  def ask_for_account(form, accounts = Account)
    redirect_to new_account_path(for: form) if accounts.none?
  end

  # What the picker offers.
  def load_categories
    @categories = Category.active.principal.includes(:children).by_name.group_by(&:kind)
  end
end
