# frozen_string_literal: true

module CategoriesHelper
  # The icon of a category comes from its name, so that a new one has its own without being asked. The first that matches.
  CATEGORY_ICONS = {
    /cartao|cartoes|fatura/ => "credit-card", /transferencia/ => "arrow-left-right", /salario/ => "banknote",
    /mercado|feira/ => "shopping-cart", /saude|farmacia|medic/ => "heart-pulse", /carro|combustivel|transporte/ => "car",
    /comida|restaurante|delivery/ => "utensils", /assinatura|streaming/ => "tv", /viage/ => "plane", /roupa/ => "shirt",
    /esporte|academia/ => "dumbbell", /cuidado|beleza/ => "scissors", /presente|doac/ => "gift", /familia|filho/ => "users",
    /casa|moradia|aluguel|custosfixos/ => "house", /conforto/ => "armchair", /prazer|lazer/ => "party-popper",
    /conhecimento|educac|escola|curso/ => "graduation-cap", /liberdade|investimento/ => "trending-up", /meta/ => "flag",
    /imposto|taxa|tarifa/ => "receipt", /^pets?$/ => "paw-print"
  }.freeze
  TONES = %w[bg-tone-1 bg-tone-2 bg-tone-3 bg-tone-4 bg-tone-5 bg-tone-6 bg-tone-7 bg-tone-8].freeze
  BADGE_SIZES = { md: ["size-10", "size-5"], sm: ["-ml-1 size-7", "size-4"] }.freeze

  # Every category in use, each parent before its own, from what the controller loaded by kind.
  def category_options(categories)
    categories.values.flatten.flat_map do |parent|
      [[parent.name, parent.id], *parent.children.reject(&:archived?).map { ["#{parent.name} › #{it.name}", it.id] }]
    end
  end

  # The circle that goes with the name of a category. The ones inside another have its color.
  def category_badge(category, size: :md)
    circle, icon = BADGE_SIZES.fetch(size)
    look = category ? "#{category_tone(category)} text-on-tone" : "border border-dashed border-line-strong text-ink-muted"
    tag.span(lucide_icon(category_icon(category), class: icon, "aria-hidden": true),
             class: "flex shrink-0 items-center justify-center rounded-full #{circle} #{look}")
  end

  private

  def category_icon(category)
    return "circle-question-mark" unless category

    CATEGORY_ICONS.find { |name, _| Entry.name_key(category.name).match?(name) }&.last || "tag"
  end

  def category_tone(category)
    category.internal? ? "bg-tone-neutral" : TONES[(category.parent_id || category.id) % TONES.size]
  end
end
