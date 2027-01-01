# frozen_string_literal: true

class EntryRepetitionsController < EverydayController
  # What is already written stays.
  def destroy
    entry = Entry.find(params[:entry_id])
    entry.update!(repeats_on: nil)
    redirect_back_or_to entries_path, notice: t(".destroyed", description: entry.description), status: :see_other
  end
end
