# frozen_string_literal: true

module ApplicationHelper
  # Tailwind scans these strings to compile the utilities, so every class stays spelled out.
  BUTTON_BASE = "inline-flex min-h-touch w-full items-center justify-center gap-2 rounded-md px-4 " \
                "text-base font-semibold transition-colors focus-visible:outline-2 " \
                "focus-visible:outline-offset-2 focus-visible:outline-focus " \
                "disabled:cursor-not-allowed aria-busy:cursor-wait sm:w-auto"

  BUTTON_VARIANTS = {
    primary: "bg-primary text-on-primary hover:bg-primary-hover " \
             "disabled:bg-surface-sunken disabled:text-ink-disabled",
    secondary: "border border-line-strong bg-surface text-ink hover:bg-surface-hover " \
               "disabled:border-line disabled:bg-surface disabled:text-ink-disabled",
    ghost: "text-primary hover:bg-primary-soft hover:text-on-primary-soft " \
           "disabled:bg-transparent disabled:text-ink-disabled",
    danger: "bg-danger text-on-danger hover:bg-danger-hover " \
            "disabled:bg-surface-sunken disabled:text-ink-disabled"
  }.freeze

  FIELD_INPUT = "block w-full min-h-touch rounded-md border border-line-strong bg-surface px-3 " \
                "text-base text-ink placeholder:text-ink-subtle hover:border-ink-muted " \
                "focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-focus " \
                "focus-visible:border-primary aria-invalid:border-danger aria-invalid:hover:border-danger"

  def button_classes(variant = :primary)
    "#{BUTTON_BASE} #{BUTTON_VARIANTS.fetch(variant)}"
  end

  # The name of each page in the navigation, its path and whether it is the one open.
  def nav_items
    items = current_area == "everyday" ? everyday_items : investment_items
    items.map { |name, path, pages| [name, path, pages.intersect?([controller_name, "#{controller_name}##{action_name}"])] }
  end

  def field_input_classes
    FIELD_INPUT
  end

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
    [
      [:review, review_path, %w[reviews accuracies payables]],
      [:budget, budget_path, %w[budgets budget_plans]],
      [:entries, entries_path, %w[entries]],
      [:categories, categories_path, %w[categories]],
      [:banks, bank_accesses_path, %w[bank_accesses organizze_imports]]
    ]
  end

  def investment_items
    [
      [:portfolio, portfolio_path, %w[portfolios holdings]],
      [:contribution, new_contribution_path, %w[contributions#new]],
      [:goals, goals_path, %w[goals]],
      [:questions, questions_path, %w[questions]],
      [:history, contributions_path, %w[contributions#index]]
    ]
  end
end
