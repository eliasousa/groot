# frozen_string_literal: true

class TransferRefusalsController < EverydayController
  def create
    Entry.unconfirmed.where(id: params.expect(:key).split("-")).update_all(not_transfer: true, updated_at: Time.current)
    redirect_to review_path, status: :see_other
  end
end
