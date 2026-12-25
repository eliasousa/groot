# frozen_string_literal: true

class OfxImportsController < EverydayController
  before_action -> { ask_for_account("ofx_import") }, only: :new

  def new
    @import = Ofx::Import.new(account_id: params[:account])
  end

  def create
    @import = Ofx::Import.new(params.expect(ofx_import: %i[file account_id]))

    if @import.run
      GuessCategoriesJob.perform_later
      redirect_to review_path, notice: t(".imported", count: @import.count, name: @import.account.name), status: :see_other
    else
      render :new, status: :unprocessable_content
    end
  end
end
