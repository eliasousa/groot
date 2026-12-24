# frozen_string_literal: true

class CategoriesController < EverydayController
  before_action :set_category, only: %i[edit update]

  def index
    load_categories
    @archived = Category.where.not(archived_at: nil).includes(:parent).by_name
  end

  def new
    @category = Category.new(params.permit(:parent_id, :kind))
  end

  def create
    @category = Category.new(params.expect(category: %i[name kind parent_id]))

    if @category.save
      redirect_to categories_path, notice: t(".created", name: @category.name), status: :see_other
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @category.update(params.expect(category: %i[name]))
      redirect_to categories_path, notice: t(".updated", name: @category.name), status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def set_category
    @category = Category.active.find(params[:id])
  end
end
