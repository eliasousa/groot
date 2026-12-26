# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Categories" do
  def titles = page.css("main ul[role=list] a[href$='/edit']").map(&:text)

  it "adds, renames, archives and brings back" do
    get categories_path
    expect(titles).to include("Conforto", "Salário")

    get new_category_path(kind: "income")
    expect(page.text).to include("Receitas")
    post categories_path, params: { category: { name: "", kind: "income" } }
    expect(response).to have_http_status(:unprocessable_content)
    post categories_path, params: { category: { name: "Aulas", kind: "income" } }
    expect(flash[:notice]).to eq("Aulas adicionada.")
    category = Category.find_by!(name: "Aulas")

    get new_category_path(parent_id: category.id)
    expect(page.text).to include("Dentro de Aulas")
    post categories_path, params: { category: { name: "Inglês", parent_id: category.id } }
    expect(category.children.sole).to be_income

    get edit_category_path(category.children.sole)
    expect(page.text).to include("Arquivar categoria")
    get edit_category_path(category)
    patch category_path(category), params: { category: { name: " " } }
    expect(response).to have_http_status(:unprocessable_content)
    patch category_path(category), params: { category: { name: "Cursos", kind: "expense" } }
    expect(category.reload).to have_attributes(name: "Cursos", kind: "income")

    post category_archive_path(category)
    expect(flash[:notice]).to eq("Cursos arquivada.")
    get categories_path
    expect(page.at_css("[aria-labelledby=archived]").text).to include("Cursos › Inglês")
    delete category_archive_path(category)
    expect(category.reload).not_to be_archived
  end

  it "says why one can't be archived" do
    get categories_path
    post category_archive_path(Category.find_by!(name: "Metas"))

    expect(flash[:alert]).to include("tem uma parte do salário")
    get edit_category_path(Category.salary)
    expect(page.text).not_to include("Arquivar categoria")
  end
end
