# frozen_string_literal: true

class BudgetsController < EverydayController
  before_action :set_budget

  def show
  end

  def edit
  end

  def update
    if @budget.adjust(params.expect(budget: [amounts: {}])[:amounts].to_h.transform_keys(&:to_i))
      redirect_to budget_path(month: @budget.month.strftime("%Y-%m")), notice: t(".updated"), status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def set_budget
    @budget = Budget.new(month_param)
  end
end
