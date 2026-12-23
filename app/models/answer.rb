# frozen_string_literal: true

class Answer < ApplicationRecord
  belongs_to :holding
  belongs_to :question

  validate :question_is_about_the_holding, if: :question

  def points = yes? ? 1 : -1

  private

  def question_is_about_the_holding
    return if question.portfolio_id == holding.portfolio_id && question.questionnaire == holding.questionnaire

    errors.add(:question, :invalid)
  end
end
