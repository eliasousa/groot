# frozen_string_literal: true

module CategoriesHelper
  # Every category in use, each parent before its own, from what the controller loaded by kind.
  def category_options(categories)
    categories.values.flatten.flat_map do |parent|
      [[parent.name, parent.id], *parent.children.reject(&:archived?).map { ["#{parent.name} › #{it.name}", it.id] }]
    end
  end
end
