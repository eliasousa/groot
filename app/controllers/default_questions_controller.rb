# frozen_string_literal: true

class DefaultQuestionsController < ApplicationController
  def create
    current_portfolio.restore_default_questions
    redirect_to questions_path, notice: t(".created"), status: :see_other
  end
end
