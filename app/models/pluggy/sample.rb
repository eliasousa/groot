# frozen_string_literal: true

# A family's banks made up to try the app with, in the format Pluggy answers in. Its past goes on from month to month,
# and the last days before it was loaded have one of everything the app has to deal with.
class Pluggy::Sample
  SANTANDER = "5a000000-0000-4000-8000-000000000001"
  NUBANK = "5a000000-0000-4000-8000-000000000002"
  BRADESCO = "5a000000-0000-4000-8000-000000000003"

  BANKS = {
    SANTANDER => { name: "Santander", status: "UPDATED", accounts: %w[santander card] },
    BRADESCO => { name: "Bradesco", status: "LOGIN_ERROR", accounts: %w[bradesco] },
    NUBANK => { name: "Nubank", status: "UPDATED", accounts: %w[nubank] }
  }.freeze
  ACCOUNTS = {
    "santander" => { type: "BANK", name: "Conta Santander", number: "0001/12345-1111", balance: 5178.39 },
    "card" => { type: "CREDIT", name: "Cartão Santander", number: "1111", balance: 3120.4 },
    "bradesco" => { type: "BANK", name: "Conta Bradesco", number: "0002/9876-0", balance: 70.18 },
    "nubank" => { type: "BANK", name: "Conta Nubank", number: "0003/5555-0", balance: 272.5 }
  }.freeze

  # Day of the month, account, description, amount, final of the card and category.
  EVERY_MONTH = [
    [5, "santander", "SALARIO EMPRESA ALFA LTDA", 12_345.67, nil, "Salário"],
    [6, "santander", "PIX ENVIADO CORRETORA BETA", -3700, nil, "Liberdade Financeira"],
    [7, "santander", "ALUGUEL IMOBILIARIA CENTRO", -1650, nil, "Casa"],
    [8, "card", "MERCADO BOM", -412.35, "1111", "Mercado"],
    [9, "card", "NETFLIX.COM", -55.9, "1111", "Assinaturas"],
    [10, "santander", "PAGAMENTO FATURA CARTAO", -2980.12, nil, "Pagamento de fatura"],
    [11, "card", "FARMACIA VIDA", -88.4, "1111", "Saúde"],
    [12, "card", "FARMACIA VIDA", -61.2, "2222", "Cartões adicionais"],
    [14, "card", "MERCADO BOM", -368.9, "1111", "Mercado"],
    [15, "card", "SALAO DA ANA", -140, "2222", "Cartões adicionais"],
    [16, "card", "IFOOD *RESTAURANTE LUA", -79.9, "1111", "Comida fora"],
    [18, "card", "POSTO SOL", -230, "1111", "Carro"],
    [19, "bradesco", "TARIFA MENSAL", -12.9, nil, "Custos Fixos"],
    [20, "nubank", "ESCOLA DE INGLES", -120, nil, "Conhecimento"],
    [21, "card", "LOJA AZUL", -99.9, "2222", "Cartões adicionais"]
  ].freeze
  UNEVEN = [
    [70, "card", "UBER TRIP", -24.5, "1111", "Carro"],
    [48, "card", "UBER TRIP", -31.2, "1111", "Viagens"],
    [27, "card", "UBER TRIP", -18.7, "1111", "Carro"],
    [40, "card", "CINEMA CENTRAL", -64, "1111", "Prazeres"]
  ].freeze
  # Days before it was loaded, account, description, amount and final of the card. These wait to be reviewed.
  RECENT = [
    [6, "card", "Mercado Bom #0042", -287.6, "1111"],
    [5, "card", "FARMACIA VIDA", -45.3, "1111"],
    [5, "card", "FARMACIA VIDA", -72.15, "2222"],
    [4, "card", "UBER TRIP", -22.9, "1111"],
    [4, "card", "CINEMA CENTRAL", -58, "1111"],
    [3, "card", "LIVRARIA NOVA", -84.9, "2222"],
    [3, "card", "LIVRARIA NOVA", -39.9, "1111"],
    [2, "santander", "PIX ENVIADO MARIA", -1000, nil],
    [2, "nubank", "PIX RECEBIDO CONTA FAMILIA", 1000, nil],
    [2, "santander", "PAGAMENTO FATURA CARTAO", -500, nil],
    [2, "card", "ESTORNO MERCADO BOM", 80, "1111"],
    [1, "santander", "PIX ENVIADO JOAO PEREIRA", -150, nil],
    [1, "card", "MERCADO BOM", -193.44, "1111"]
  ].freeze
  # A purchase in installments: account, description, amount of each one, how many, final and months ago it was made.
  INSTALLMENTS = ["card", "MOVEIS CASA NOVA", -210, 6, "1111", 2].freeze
  MONTHS = 3

  # Fills an empty app with it, with the past already confirmed. Never where someone's real banks are.
  def self.load
    raise "There are banks here already" if BankAccess.exists?

    Category.start
    { "Você" => [SANTANDER, BRADESCO], "Família" => [NUBANK] }.each do |name, item_ids|
      BankAccess.create!(name:, sample: true, item_ids: item_ids.join("\n"))
    end
    BankConnection.sync_all
    History.new.confirm
  end

  def initialize(loaded_on = BankAccess.where(sample: true).minimum(:created_at).to_date)
    @loaded_on = loaded_on
  end

  def item(id)
    bank = BANKS.fetch(id)
    updated_at = bank[:status] == "UPDATED" ? Time.current.beginning_of_day + 6.hours : @loaded_on.days_ago(9).noon
    {
      "id" => id, "connector" => { "name" => bank[:name] }, "status" => bank[:status], "executionStatus" => "SUCCESS",
      "lastUpdatedAt" => [updated_at, Time.current].min.utc.iso8601(3),
      "consentExpiresAt" => @loaded_on.next_year.noon.utc.iso8601(3)
    }
  end

  def accounts(item_id)
    BANKS.fetch(item_id)[:accounts].map do |id|
      account = ACCOUNTS.fetch(id)
      due = { "creditData" => { "balanceDueDate" => iso(next_due_on) } } if id == "card"
      { "id" => id, **account.slice(:type, :name, :number, :balance).stringify_keys, **due.to_h }
    end
  end

  def bills(account_id)
    (1..MONTHS).map do |ago|
      due_on = next_due_on.months_ago(ago)
      { "id" => "#{account_id}-#{due_on}", "dueDate" => iso(due_on), "totalAmount" => 2980.12 }
    end
  end

  def transactions(account_id)
    (monthly + uneven + recent + installments).select { |row| row[:account] == account_id && row[:date] <= Date.current }.
      map { transaction(**it) }
  end

  # The category this family gave to each thing in the past, by description, final of the card and amount.
  def self.categories
    (EVERY_MONTH + UNEVEN).to_h { |_, _, name, amount, final, category| [[name, final, (amount * 100).round], category] }.
      merge(["MOVEIS CASA NOVA", "1111", -21_000] => "Casa")
  end

  private

  def monthly
    first = @loaded_on.months_ago(MONTHS).beginning_of_month
    last_days = @loaded_on.days_ago(RECENT.first.first)..@loaded_on
    months = (0..).lazy.map { first.months_since(it) }.take_while { it <= Date.current }.to_a
    months.flat_map do |month|
      EVERY_MONTH.map { |day, *row| purchase(month + (day - 1), *row) }.reject { last_days.cover?(it[:date]) }
    end
  end

  def uneven = UNEVEN.map { |days, *row| purchase(@loaded_on.days_ago(days), *row) }

  def recent = RECENT.map { |days, *row| purchase(@loaded_on.days_ago(days), *row) }

  def purchase(date, account, description, amount, final, _category = nil)
    { date:, account:, description:, amount:, final: }
  end

  def installments
    account, description, amount, total, final, months_ago = INSTALLMENTS
    bought_on = @loaded_on.days_ago(1).months_ago(months_ago)
    (1..total).map do |number|
      { date: bought_on.months_since(number - 1), account:, description:, amount:, final:, bought_on:, number:, total: }
    end
  end

  # As the bank says it: in a card, what is spent is positive.
  def transaction(date:, account:, description:, amount:, final:, bought_on: nil, number: nil, total: nil)
    card = account == "card"
    id = [account, date, description, final].compact.join("-").parameterize
    {
      "id" => id, "providerId" => "bank-#{id}", "date" => iso(date),
      "description" => description, "amount" => card ? -amount : amount, "currencyCode" => "BRL",
      "type" => amount.positive? ? "CREDIT" : "DEBIT", "status" => "POSTED",
      "operationType" => description.start_with?("PAGAMENTO FATURA") ? "PAGAMENTO_FATURA" : nil,
      "creditCardMetadata" => (card_metadata(date, final, bought_on, number, total) if card)
    }
  end

  def card_metadata(date, final, bought_on, number, total)
    due_on = date.day < 25 ? date.next_month : date.months_since(2)
    closed = due_on.beginning_of_month < next_due_on.beginning_of_month
    {
      "cardNumber" => final, "purchaseDate" => (iso(bought_on) if bought_on), "installmentNumber" => number,
      "totalInstallments" => total, "billForecastDate" => due_on.strftime("%Y-%m"),
      "billId" => ("card-#{due_on.change(day: 5)}" if closed)
    }.compact
  end

  def next_due_on = Date.current.next_month.change(day: 5)

  def iso(date) = date.in_time_zone.utc.iso8601(3)
end
