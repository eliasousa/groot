# frozen_string_literal: true

class ReconciliationsController < EverydayController
  before_action -> { ask_for_account("reconciliation", Account.unconnected) }, only: :new

  def new
    @upload = Reconciliation::Upload.new(account_id: params[:account])
  end

  # What was found isn't kept anywhere, so it is shown here. Turbo only takes a page from a form with this status.
  def create
    @upload = Reconciliation::Upload.new(params.expect(reconciliation_upload: %i[file password account_id amount_column file_token]))
    found = @upload.run
    @reconciliation = @upload.reconciliation
    render (found ? :show : :new), status: :unprocessable_content
  end

  def update
    reconciliation = Reconciliation.resume(params.expect(:rows_token))
    return redirect_to new_reconciliation_path, alert: t(".expired"), status: :see_other unless reconciliation

    adjusted = reconciliation.adjust(**params.permit(missing: [], different: [], extra: []).to_h.symbolize_keys)
    GuessCategoriesJob.perform_later if adjusted.launched.positive?
    redirect_to (adjusted.launched.positive? ? review_path : entries_path),
                notice: t(".adjusted", count: adjusted.total, name: reconciliation.account.name), status: :see_other
  end
end
