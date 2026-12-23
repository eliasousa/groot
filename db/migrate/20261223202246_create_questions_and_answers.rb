# frozen_string_literal: true

class CreateQuestionsAndAnswers < ActiveRecord::Migration[8.1]
  def change
    create_table :questions do |t|
      t.references :portfolio, null: false, foreign_key: true, index: false
      t.string :questionnaire, null: false
      t.integer :default_number
      t.string :criterion, null: false
      t.string :text, null: false
      t.timestamps

      t.index %i[portfolio_id default_number], unique: true
    end

    create_table :answers do |t|
      t.references :holding, null: false, foreign_key: true, index: false
      t.references :question, null: false, foreign_key: true
      t.boolean :yes, null: false
      t.timestamps

      t.index %i[holding_id question_id], unique: true
    end

    reversible do |direction|
      direction.up { Portfolio.find_each(&:restore_default_questions) }
    end
  end
end
