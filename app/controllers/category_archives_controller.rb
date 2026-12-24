# frozen_string_literal: true

class CategoryArchivesController < EverydayController
  before_action :set_category

  def create
    answer @category.archive
  end

  def destroy
    answer @category.unarchive
  end

  private

  def set_category
    @category = Category.find(params[:category_id])
  end

  def answer(done)
    if done
      redirect_to categories_path, notice: t(".done", name: @category.name), status: :see_other
    else
      redirect_to categories_path, alert: @category.errors.full_messages.to_sentence, status: :see_other
    end
  end
end
