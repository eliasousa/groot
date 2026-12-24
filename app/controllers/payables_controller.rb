# frozen_string_literal: true

class PayablesController < EverydayController
  before_action :set_payable, only: %i[edit update destroy]

  def index
    @rows = Payable::Calendar.new.rows
  end

  def new
    @payable = Payable.new
  end

  def create
    @payable = Payable.new(payable_params)

    if @payable.save
      redirect_to payables_path, notice: t(".created", name: @payable.description), status: :see_other
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @payable.update(payable_params)
      redirect_to payables_path, notice: t(".updated", name: @payable.description), status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @payable.destroy!
    redirect_to payables_path, notice: t(".destroyed", name: @payable.description), status: :see_other
  end

  private

  def set_payable
    @payable = Payable.find(params[:id])
  end

  def payable_params
    params.expect(payable: %i[description amount due_day bank_text])
  end
end
