# frozen_string_literal: true

namespace :portfolio do
  desc "Show what the JSON in FILE would change in the portfolio, saving nothing"
  task preview: :environment do
    import = Portfolio.current.import(File.read(ENV.fetch("FILE")))
    abort import.errors.join("\n") if import.errors.any?

    puts ApplicationController.render("portfolios/import", formats: :text, layout: false, locals: { import: })
  end

  desc "Bring the prices and the dollar up to date"
  task update_prices: :environment do
    portfolio = Portfolio.current
    abort I18n.t("prices.update.unavailable") unless portfolio.update_prices

    unknown = portfolio.holdings.select { it.price_error }.map(&:name)
    puts I18n.t("prices.update.updated"), *unknown.map { "#{it}: #{I18n.t("portfolios.holding.unknown")}" }
  end

  desc "Show it and save it"
  task import: :preview do
    Portfolio.current.import(File.read(ENV.fetch("FILE"))).save!
    puts "", I18n.t("portfolios.import.saved")
  end
end
