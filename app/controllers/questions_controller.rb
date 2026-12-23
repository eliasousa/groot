# frozen_string_literal: true

class QuestionsController < ApplicationController
  before_action :set_question, only: %i[edit update destroy]

  def index
    @questions = current_portfolio.questions.group_by(&:questionnaire)
  end

  def new
    @question = current_portfolio.questions.new(questionnaire: params.expect(:questionnaire))
  end

  def create
    @question = current_portfolio.questions.new(question_params)

    if @question.save
      redirect_to questions_path, notice: t(".created"), status: :see_other
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @question.update(question_params.except(:questionnaire))
      redirect_to questions_path, notice: t(".updated"), status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @question.destroy!
    redirect_to questions_path, notice: t(".destroyed"), status: :see_other
  end

  private

  def set_question
    @question = current_portfolio.questions.find(params[:id])
  end

  def question_params
    params.expect(question: %i[questionnaire criterion text])
  end
end
