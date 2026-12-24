# frozen_string_literal: true

class AccuraciesController < EverydayController
  def show
    @months = Entry::Accuracy.by_month
  end
end
