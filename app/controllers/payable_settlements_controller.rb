# frozen_string_literal: true

class PayableSettlementsController < EverydayController
  before_action -> { @payable = Payable.find(params[:payable_id]) }

  def create
    @payable.settlements.find_or_create_by!(month: month_param)
    redirect_back_or_to review_path, status: :see_other
  end

  def destroy
    @payable.settlements.find(params[:id]).destroy!
    redirect_back_or_to payables_path, status: :see_other
  end
end
