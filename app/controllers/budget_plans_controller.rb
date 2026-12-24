# frozen_string_literal: true

class BudgetPlansController < EverydayController
  def edit
    @plan = BudgetPlan.current
    load_principals
  end

  def update
    @plan = BudgetPlan.changed(params.expect(budget_plan: [percents: {}])[:percents].to_h.transform_keys(&:to_i))

    if @plan.save
      redirect_to budget_path, notice: t(".updated"), status: :see_other
    else
      load_principals
      render :edit, status: :unprocessable_content
    end
  end

  private

  def load_principals
    @principals = Category.active.expense.principal.by_name.sort_by { -@plan.percent_of(it) }
  end
end
