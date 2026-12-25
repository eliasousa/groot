# frozen_string_literal: true

class ReviewsController < EverydayController
  def show
    @review = Review.new
    @started = started?
    @connected = BankConnection.exists?
    @problems = BankConnection.with_problem
    @dues = Payable::Calendar.new.pressing
    load_categories if @review.items.any?
  end
end
