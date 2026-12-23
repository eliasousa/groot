# frozen_string_literal: true

# A backup of the prototype this app came from, as docs/requirements.md describes ("Importar do protótipo"). It takes
# the place of everything in the portfolio, or changes nothing when it isn't valid.
class Portfolio::Backup
  CLASSES = {
    "acoes_br" => "national_stocks", "acoes_int" => "international_stocks", "fiis" => "real_estate_funds",
    "reits" => "reits", "cripto" => "crypto", "rf" => "fixed_income", "rf_int" => "international_fixed_income"
  }.freeze
  QUESTIONNAIRES = { "acoes" => "stocks", "fiis" => "real_estate" }.freeze
  ID = /\A\w+\z/

  class Invalid < StandardError; end

  def initialize(portfolio, json)
    @portfolio = portfolio
    @json = json
  end

  # Whether the backup was valid, and so is now the portfolio.
  def restore
    @data = read
    @portfolio.transaction do
      [@portfolio.contributions, @portfolio.holdings, @portfolio.questions].each(&:destroy_all)
      restore_portfolio
      @questions = @data["perguntas"].to_h { [it["id"], create_question(it)] }
      @holdings = @data["ativos"].to_h { [it["nome"], create_holding(it)] }
      list(@data["historico"]).each { create_contribution(it) }
    end
    true
  rescue Invalid, ActiveRecord::RecordInvalid, ActiveRecord::RecordNotUnique
    # The database went back by itself, but what is in memory didn't.
    @portfolio.reload
    false
  end

  private

  def read
    data = JSON.parse(@json, decimal_class: BigDecimal)
    valid = data.is_a?(Hash) && data["v"] == 1 && data["metas"].is_a?(Hash) &&
            identified?(data["ativos"]) && identified?(data["perguntas"])
    valid ? data : raise(Invalid)
  rescue JSON::ParserError, EncodingError
    raise Invalid
  end

  def identified?(items)
    items.is_a?(Array) && items.all? { it.is_a?(Hash) && ID.match?(it["id"].to_s) }
  end

  # The prototype keeps goals that don't add up to 100%, and the app asks for them again.
  def restore_portfolio
    goals = CLASSES.to_h { |theirs, ours| [:"#{ours}_goal", number(@data["metas"][theirs]).to_i.clamp(0, 100)] }
    @portfolio.update_columns(**goals, dollar_rate: positive(@data["dolar"]), prices_checked_at: nil, dollar_rate_updated_at: nil)
  end

  def create_question(question)
    @portfolio.questions.create!(
      questionnaire: QUESTIONNAIRES[question["diag"]], criterion: question["criterio"], text: question["texto"],
      default_number: question["id"][/\Ap(\d|1[0-6])\z/, 1]
    )
  end

  def create_holding(holding)
    @portfolio.holdings.create!(
      asset_class_key: CLASSES[holding["classe"]], name: holding["nome"], institution: holding["local"].to_s,
      quantity: number(holding["qtd"]), price: positive(holding["preco"]), amount: number(holding["valor"]).round(2),
      typed_score: typed_score(holding), paused: holding["pausado"] == true, replies: replies(holding["resp"] || {})
    )
  end

  # The prototype goes by the answers wherever there are questions, whatever was typed.
  def typed_score(holding)
    return if holding["forca"].nil? || AssetClass.find(CLASSES[holding["classe"]])&.questionnaire

    number(holding["forca"], negative: true).round
  end

  # An answer to a question that was deleted since then is left behind.
  def replies(answers)
    raise Invalid unless answers.is_a?(Hash)

    answers.slice(*@questions.keys).to_h { |id, answer| [@questions[id].id, answer == "s" ? "yes" : "no"] }
  end

  def create_contribution(contribution)
    raise Invalid unless contribution.is_a?(Hash)

    total = number(contribution["total"]).round(2)
    @portfolio.contributions.create!(
      amount: total, created_at: Time.zone.parse(contribution["data"].to_s) || raise(Invalid),
      purchases: list(contribution["itens"]).map { purchase(it) }
    )
  rescue ArgumentError
    raise Invalid
  end

  def purchase(item)
    raise Invalid unless item.is_a?(Hash)

    holding = @holdings[item["nome"]]
    Purchase.new(
      holding:, asset_class_key: holding&.asset_class_key, name: item["nome"].to_s, cost: number(item["valor"]).round(2),
      quantity: positive(item["qtd"])
    )
  end

  def list(value)
    return value || [] if value.nil? || value.is_a?(Array)

    raise Invalid
  end

  # What is missing counts as zero, as it does in the prototype.
  def number(value, negative: false)
    raise Invalid unless value.nil? || value.is_a?(Numeric)

    number = value.to_d
    raise Invalid if number.negative? && !negative

    number
  end

  def positive(value)
    number(value).nonzero?
  end
end
