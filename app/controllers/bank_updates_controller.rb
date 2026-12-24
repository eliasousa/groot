# frozen_string_literal: true

class BankUpdatesController < EverydayController
  def create
    answered = BankConnection.sync_all
    GuessCategoriesJob.perform_later
    flash[answered ? :notice : :alert] = t(answered ? ".updated" : ".incomplete")
    redirect_back_or_to review_path, status: :see_other
  end
end
