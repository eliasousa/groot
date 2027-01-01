# frozen_string_literal: true

module ApplicationHelper
  # Tailwind scans these strings to compile the utilities, so every class stays spelled out.
  BUTTON_BASE = "inline-flex min-h-touch items-center justify-center gap-2 rounded-md px-4 " \
                "text-base font-medium transition-colors focus-visible:outline-2 " \
                "focus-visible:outline-offset-2 focus-visible:outline-focus " \
                "disabled:cursor-not-allowed aria-busy:cursor-wait"

  BUTTON_VARIANTS = {
    primary: "bg-primary text-on-primary hover:bg-primary-hover " \
             "disabled:bg-surface-sunken disabled:text-ink-disabled",
    secondary: "bg-ink/6 text-ink hover:bg-ink/10 disabled:bg-ink/6 disabled:text-ink-disabled",
    ghost: "text-ink-muted hover:bg-ink/6 hover:text-ink disabled:bg-transparent disabled:text-ink-disabled",
    remove: "text-danger-ink hover:bg-danger-soft disabled:bg-transparent disabled:text-ink-disabled",
    soft: "bg-primary-soft text-on-primary-soft hover:bg-primary hover:text-on-primary " \
          "disabled:bg-surface-sunken disabled:text-ink-disabled",
    danger: "bg-danger text-on-danger hover:bg-danger-hover " \
            "disabled:bg-surface-sunken disabled:text-ink-disabled"
  }.freeze

  FIELD_INPUT = "block w-full min-h-touch rounded-md border border-line-strong bg-surface px-3 " \
                "text-base text-ink placeholder:text-ink-subtle hover:border-ink-muted " \
                "focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-focus " \
                "focus-visible:border-primary aria-invalid:border-danger aria-invalid:hover:border-danger"

  CARD = "rounded-lg border border-line bg-surface shadow-xs"

  # On a phone a button takes the whole width, unless it has to `fit` beside something.
  def button_classes(variant = :primary, fit: false)
    "#{BUTTON_BASE} #{fit ? "shrink-0 whitespace-nowrap" : "w-full sm:w-auto"} #{BUTTON_VARIANTS.fetch(variant)}"
  end

  # A page in the menu. `only` says where it is, when it isn't in both: a :phone has room for five, and the rest are under
  # "Mais"; a :wide screen shows them all.
  NavItem = Data.define(:name, :icon, :path, :current, :only, :count)

  def nav_items
    items = current_area == "everyday" ? everyday_items : investment_items
    items.map do |name, icon, path, pages, only|
      current = pages.intersect?([controller_name, "#{controller_name}##{action_name}"])
      NavItem.new(name:, icon:, path:, current:, only:, count: (Entry.to_review.count if name == :review))
    end
  end

  def field_input_classes
    FIELD_INPUT
  end

  def card_classes = CARD

  # The space after the unit is non-breaking, so an amount never wraps away from its currency.
  def money(amount)
    number_to_currency(amount, format: "%u\u00A0%n")
  end

  # While the values are hidden, an amount gives way to the part it is of a `whole`, or to dots.
  def private_money(amount, whole: nil)
    instead = whole&.positive? ? percentage(amount / whole * 100) : "••••"
    safe_join([tag.span(money(amount), class: "values-hidden:hidden"), tag.span(instead, class: "hidden values-hidden:inline")], " ")
  end

  def percentage(value)
    number_to_percentage(value, precision: 1)
  end

  # With the decimals it has.
  def number(value, decimals: 0)
    number_with_precision(value, precision: [value.scale, decimals].max, delimiter: t("number.format.delimiter"))
  end

  # A number as its field shows it, or as it was typed when it isn't one.
  def number_field_value(record, name, decimals: 0)
    value = record.public_send(name)
    value ? number(value, decimals:) : record.public_send(:"#{name}_before_type_cast")
  end

  private

  def everyday_items
    others = %w[payables categories bank_accesses accounts organizze_imports accuracies]
    [
      [:overview, "house", overview_path, %w[overviews]],
      [:entries, "list", entries_path, %w[entries ofx_imports reconciliations]],
      [:review, "circle-check", review_path, %w[reviews]],
      [:budget, "target", budget_path, %w[budgets budget_plans]],
      [:payables, "calendar-clock", payables_path, %w[payables], :wide],
      [:categories, "tags", categories_path, %w[categories], :wide],
      [:banks, "landmark", bank_accesses_path, %w[bank_accesses accounts organizze_imports], :wide],
      [:accuracy, "gauge", accuracy_path, %w[accuracies], :wide],
      [:more, "ellipsis", menu_path, ["menus", *others], :phone]
    ]
  end

  def investment_items
    [
      [:portfolio, "sprout", portfolio_path, %w[portfolios holdings]],
      [:contribution, "circle-plus", new_contribution_path, %w[contributions#new]],
      [:goals, "target", goals_path, %w[goals]],
      [:questions, "circle-question-mark", questions_path, %w[questions]],
      [:history, "history", contributions_path, %w[contributions#index]]
    ]
  end
end
