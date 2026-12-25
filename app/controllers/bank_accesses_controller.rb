# frozen_string_literal: true

class BankAccessesController < EverydayController
  before_action :set_access, only: %i[edit update destroy]

  def index
    @accesses = BankAccess.includes(bank_connections: :accounts).order(:id)
    @accounts = Account.unconnected.in_order
  end

  def new
    @access = BankAccess.new
  end

  def create
    @access = BankAccess.new(access_params)
    save(:new)
  end

  def edit
  end

  def update
    @access.assign_attributes(access_params)
    save(:edit)
  end

  def destroy
    @access.destroy!
    redirect_to bank_accesses_path, notice: t(".destroyed", name: @access.name), status: :see_other
  end

  private

  # The banks are read right away, so what is wrong shows up now.
  def save(form)
    return render form, status: :unprocessable_content unless @access.save

    @access.bank_connections.each(&:sync)
    GuessCategoriesJob.perform_later
    redirect_to bank_accesses_path, notice: t("bank_accesses.saved", name: @access.name), status: :see_other
  end

  def set_access
    @access = BankAccess.find(params[:id])
  end

  def access_params
    params.expect(bank_access: %i[name client_id client_secret item_ids])
  end
end
