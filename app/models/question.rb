# frozen_string_literal: true

# A yes or no question about the quality of a holding, worded so that yes is always the good answer.
class Question < ApplicationRecord
  QUESTIONNAIRES = %w[stocks real_estate].freeze

  belongs_to :portfolio
  has_many :answers, dependent: :delete_all

  # The default ones first, in their order, and then the ones added.
  scope :in_order, -> { order(Arel.sql("default_number IS NULL"), :default_number, :id) }

  normalizes :criterion, :text, with: -> { it.squish }

  validates :questionnaire, inclusion: { in: QUESTIONNAIRES }
  validates :criterion, :text, presence: true

  # Their place in the list is what tells them apart when they are brought back.
  def self.defaults
    QUESTIONNAIRES.flat_map do |questionnaire|
      I18n.t(questionnaire, scope: :questions_to_start_with).map { { questionnaire:, **it } }
    end.each_with_index.map { |question, default_number| { default_number:, **question } }
  end
end
