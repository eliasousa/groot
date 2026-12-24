# frozen_string_literal: true

class ConfirmationsController < EverydayController
  # The page comes back to where it was, without a message that would push what is being read down.
  def create
    Entry.confirm(choices)
    redirect_back_or_to review_path, status: :see_other
  end

  private

  # Either the category shown for each one, or the same one for all of them. A key has the ids of a whole transfer.
  def choices
    keys = params[:category_id] ? params.expect(keys: []) : []
    shown = params.permit(choices: {}).to_h.fetch(:choices, {})
    keys.index_with { params[:category_id] }.merge(shown).to_h { |key, category_id| [key.split("-").map(&:to_i), category_id.to_i] }
  end
end
