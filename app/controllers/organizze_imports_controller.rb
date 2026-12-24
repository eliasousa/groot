# frozen_string_literal: true

class OrganizzeImportsController < EverydayController
  def new
    @import = Organizze::Import.new
  end

  def create
    @import = Organizze::Import.new(params.expect(organizze_import: [:email, :token, { accounts: [] }]))

    if @import.run
      GuessCategoriesJob.perform_later
      redirect_to review_path, notice: t(".imported", count: @import.count), status: :see_other
    else
      render :new, status: :unprocessable_content
    end
  end
end
