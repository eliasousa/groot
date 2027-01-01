# frozen_string_literal: true

# The accounts and cards the owner keeps without a bank connected. The others are the bank's.
class AccountsController < EverydayController
  before_action :set_account, only: %i[edit update destroy]

  def new
    @account = Account.new(kind: "checking")
  end

  def create
    @account = Account.new(params.expect(account: %i[name kind]))
    return render :new, status: :unprocessable_content unless @account.save

    redirect_to next_path, notice: t(".created", name: @account.name), status: :see_other
  end

  def edit
  end

  def update
    if @account.update(params.expect(account: [:name]))
      redirect_to bank_accesses_path, notice: t(".updated", name: @account.name), status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @account.destroy!
    redirect_to bank_accesses_path, notice: t(".destroyed", name: @account.name), status: :see_other
  end

  private

  def set_account
    @account = Account.unconnected.find(params[:id])
  end

  # Back to what needed an account to begin.
  def next_path
    case params[:for]
    when "entry" then new_entry_path(account: @account.id)
    when "ofx_import" then new_ofx_import_path(account: @account.id)
    when "reconciliation" then new_reconciliation_path(account: @account.id)
    else bank_accesses_path
    end
  end
end
