# frozen_string_literal: true

# Fills the portfolio with holdings read somewhere else, such as a screenshot or a statement. One already in the
# portfolio is updated in the fields given, a new one is added, and one that isn't mentioned stays as it is. The
# portfolio carries the changes in memory until they are saved, all of them or none.
#
# Numbers come as JSON numbers, never as text, because "1.234" is read differently in each language.
class Portfolio::Import
  FIELDS = {
    variable_income: %w[asset_class name quantity price],
    fixed_income: %w[asset_class name institution amount]
  }.freeze
  NUMBERS = %w[quantity price amount].freeze

  attr_reader :portfolio, :errors

  def initialize(portfolio, data)
    @portfolio = portfolio
    @mentioned = []
    @errors = []

    data.fetch("holdings").each { read(it) }
    check_values
  end

  def save!
    portfolio.save!
  end

  def status_of(holding)
    if holding.new_record? then :added
    elsif holding.changed? then :changed
    elsif @mentioned.include?(holding) then :unchanged
    else :not_mentioned
    end
  end

  private

  def read(entry)
    asset_class = AssetClass.find(entry["asset_class"])
    return refuse(entry, :asset_class, accepted: AssetClass::ALL.keys.join(", ")) unless asset_class

    fields = FIELDS.fetch(asset_class.fixed_income? ? :fixed_income : :variable_income)
    return refuse(entry, :fields, accepted: fields.join(", ")) if (entry.keys - fields).any?
    return refuse(entry, :numbers) unless entry.slice(*NUMBERS).values.all?(Numeric)

    fill(holding_for(entry), entry, needed: asset_class.fixed_income? ? "amount" : "quantity")
  end

  def fill(holding, entry, needed:)
    return refuse(entry, :repeated) if @mentioned.include?(holding)
    return refuse(entry, :missing, field: needed) if holding.new_record? && !entry.key?(needed)

    holding.assign_attributes(entry.slice(*NUMBERS).transform_values { written(it) })
    @mentioned << holding
  end

  def holding_for(entry)
    name, institution = entry.values_at("name", "institution").map { it.to_s.squish }

    portfolio.holdings.find do
      it.asset_class_key == entry["asset_class"] && it.name.casecmp?(name) && it.institution.casecmp?(institution)
    end || portfolio.holdings.new(asset_class_key: entry["asset_class"], name:, institution:)
  end

  # As a person would type it, so it goes through the same checks: no negatives and no decimals silently rounded.
  def written(number)
    number.to_d.to_s("F").tr(".", ",")
  end

  def refuse(entry, reason, **details)
    @errors << "#{entry["name"]}: #{I18n.t(reason, scope: "portfolios.import.errors", **details)}"
  end

  def check_values
    portfolio.valid?
    @mentioned.each do |holding|
      @errors.concat(holding.errors.full_messages.map { "#{holding.name}: #{it}" })
    end
  end
end
