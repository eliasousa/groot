# frozen_string_literal: true

# Where the everyday part opens: what needs the owner first, and then how the month is going.
class OverviewsController < EverydayController
  def show
    @connected = BankConnection.exists?
    @problems = BankConnection.with_problem
    @review = Review.new
    @budget = Budget.new(Date.current)
    @dues = Payable::Calendar.new.pressing
    @cards, @accounts = Account.connected.in_order.partition(&:card?)
    ActiveRecord::Associations::Preloader.new(records: @cards, associations: :bills).call
  end
end
