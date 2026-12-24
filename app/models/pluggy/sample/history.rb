# frozen_string_literal: true

# Confirms the past of the sample month by month, as its owner would have, leaving the last days to be reviewed.
class Pluggy::Sample::History
  SUBCATEGORIES = {
    "Custos Fixos" => ["Casa", "Mercado", "Saúde"],
    "Conforto" => ["Carro", "Comida fora", "Assinaturas"],
    "Metas" => ["Viagens"]
  }.freeze

  def confirm
    make_categories
    Account.update_all(review_since: Date.current.months_ago(Pluggy::Sample::MONTHS).beginning_of_month)
    categories = Pluggy::Sample.categories.transform_values { |name| Category.all.find { it.name == name }.id }
    recent = Pluggy::Sample::RECENT.first.first.days.ago.to_date
    past = Entry.where(occurred_on: ...recent).order(:occurred_on).to_a.select { categories[key(it)] }

    past.group_by { it.occurred_on.beginning_of_month }.each_value do |entries|
      Entry.confirm(entries.to_h { [[it.id], categories[key(it)]] })
      entries.each { |entry| Entry.where(id: entry).update_all(confirmed_at: entry.occurred_on.noon, learned_at: entry.occurred_on.noon) }
    end
  end

  private

  def key(entry) = [entry.description, entry.card_last4, entry.amount_cents]

  def make_categories
    SUBCATEGORIES.each do |parent, names|
      names.each { Category.create!(name: it, kind: "expense", parent: Category.expense.find_by!(name: parent)) }
    end
    Category.create!(name: "Cartões adicionais", kind: "expense")
  end
end
