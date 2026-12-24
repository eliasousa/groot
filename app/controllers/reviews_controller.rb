# frozen_string_literal: true

class ReviewsController < EverydayController
  def show
    @review = Review.new
    @connected = BankConnection.exists?
    @problems = BankConnection.where(status: BankConnection::PROBLEMS).includes(:bank_access)
    @dues = Payable::Calendar.new.pressing
    load_categories if @review.items.any?
  end
end
