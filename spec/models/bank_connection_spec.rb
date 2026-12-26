# frozen_string_literal: true

require "rails_helper"

RSpec.describe BankConnection do
  let(:connection) { create(:bank_connection, bank_name: nil) }
  let(:id) { connection.item_id }

  before { Category.start }

  def sync(accounts, **)
    stub_bank(id, accounts, **)
    connection.sync
  end

  describe "what comes from the bank" do
    it "brings accounts and what went in and out of them" do
      today = Date.current
      expect(sync({ bank_account => [transaction("a", "SALARIO  ALFA", 1000.1), transaction("b", "PIX", -20, on: today - 1, providerId: "p")] })).
        to be(true)

      expect(connection).to have_attributes(name: "Banco Um", status: "updated", problem: nil)
      account = Account.sole
      expect(account).to have_attributes(kind: "checking", name: "Conta corrente", last4: nil, balance_cents: 100_50, current_bill: nil)
      expect(account.entries.order(:id)).to match([
        have_attributes(description: "SALARIO ALFA", amount_cents: 1000_10, occurred_on: today, counted_on: today),
        have_attributes(amount_cents: -20_00, occurred_on: today - 1, provider_id: "p")
      ])
    end

    it "reads a card the other way around, with its final and its installments" do
      bought = Date.current.beginning_of_month.prev_month
      once = { cardNumber: "2222" }
      part = { cardNumber: "1111", installmentNumber: 2, totalInstallments: 3, purchaseDate: bought.in_time_zone.utc.iso8601(3) }
      sync({
        bank_card => [
          transaction("a", "LOJA", 50, card: once), transaction("b", "ESTORNO", -10, card: once),
          transaction("c", "TV", 100, on: bought, card: part), transaction("d", "SOFA", 100, card: part),
          transaction("e", nil, 60, card: once, amountInAccountCurrency: 333.3, descriptionRaw: "HOTEL")
        ]
      })

      entries = Entry.all.index_by(&:external_id)
      expect(entries["a"]).to have_attributes(amount_cents: -50_00, card_last4: "2222", installment: nil)
      expect(entries["b"].amount_cents).to eq(10_00)
      # All dated on the day of the purchase, each one still counts in its month.
      expect(entries["c"]).to have_attributes(installment: 2, installments: 3, occurred_on: bought, counted_on: bought.next_month)
      expect(entries["d"]).to have_attributes(purchased_on: bought, counted_on: Date.current)
      expect(entries["e"]).to have_attributes(description: "HOTEL", amount_cents: -333_30)
    end

    it "keeps an installment in the month of its bill when the bank repeats its date as the purchase" do
      day = Date.new(2026, 9, 28)
      part = { cardNumber: "1111", installmentNumber: 5, totalInstallments: 12, purchaseDate: "2026-09-28T03:00:00.000Z" }
      sync({
        bank_card => [
          transaction("a", "ANUIDADE", 10, on: day, card: { **part, billForecastDate: "2026-10" }),
          transaction("b", "TV", 10, on: day, card: { **part, billForecastDate: "2027-02" })
        ]
      })

      expect(Entry.order(:external_id).pluck(:counted_on)).to eq([day, day + 4.months])
    end

    it "goes by its main account when it comes through Pluggy Passport" do
      sync({ bank_card => [], bank_account => [] }, bank: "MeuPluggy")

      expect(connection.name).to eq("Conta corrente")

      connection.accounts.destroy_all
      sync({}, bank: "MeuPluggy")
      expect(connection.name).to eq("Banco novo")
    end

    it "reads the due date of a card, which comes without a time" do
      sync({ bank_card(creditData: { balanceDueDate: "2026-12-05" }) => [] })

      expect(Account.sole.due_on).to eq(Date.new(2026, 12, 5))
    end

    it "takes a day without its time as it is" do
      sync({ bank_account => [transaction("a", "", -1, date: "2026-12-10T00:00:00.000Z"), transaction("b", "B", -1, date: "2026-12-10T01:00:00.000Z")] })

      expect(Entry.order(:external_id).pluck(:occurred_on, :description)).
        to eq([[Date.new(2026, 12, 10), "Sem descrição"], [Date.new(2026, 12, 9), "B"]])
    end

    it "leaves only who it was in a transfer from Nubank" do
      sync({
        bank_account => [
          transaction("a", "Transferência enviada pelo Pix|LOJA AZUL", -1), transaction("b", "Transferência Recebida|FULANO", 1),
          transaction("c", "Transferência Recebida", 1), transaction("d", "Transferência Recebida|", 1),
          transaction("e", "Pagamento de fatura|Cartão", -1)
        ]
      })

      expect(Entry.order(:external_id).pluck(:description)).
        to eq(["LOJA AZUL", "FULANO", "Transferência Recebida", "Transferência Recebida|", "Pagamento de fatura|Cartão"])
    end

    it "leaves out a card that was never used, until it is" do
      card = bank_card(balance: 0)
      stub_bank(id, { bank_account => [], card => [] })
      stub_bills("cartao", [{ id: "f", dueDate: "2026-12-10", totalAmount: "0.0045" }])
      connection.sync
      expect(Account.pluck(:kind)).to eq(["checking"])

      sync({ bank_account => [], card => [transaction("a", "LOJA", 10, card: {})] })
      sync({ bank_account => [], card => [] })
      expect(Account.card.sole.entries.count).to eq(1)
    end

    it "follows the pages" do
      stub_bank(id, { bank_account => [] })
      url = "#{PluggyHelpers::PLUGGY}/v2/transactions"
      stub_request(:get, "#{url}?accountId=conta").to_return(body: { results: [transaction("a", "A", -1)], next: "?accountId=conta&after=x" }.to_json)
      stub_request(:get, "#{url}?accountId=conta&after=x").to_return(body: { results: [transaction("b", "B", -1)], next: nil }.to_json)

      connection.sync
      expect(Entry.count).to eq(2)
    end
  end

  describe "a second time" do
    let(:category) { create(:category) }

    before do
      sync({ bank_account => [transaction("a", "LOJA", -10, providerId: "p"), transaction("b", "BAR", -20, on: 1.day.ago.to_date)] })
      Entry.confirm(Entry.pluck(:id).to_h { [[it], category.id] })
    end

    it "changes what the bank changed and keeps the category" do
      sync({ bank_account => [transaction("a", "LOJA AZUL", -12), transaction("novo", "BAR", -20)] })

      expect(Entry.order(:id)).to match([
        have_attributes(external_id: "a", provider_id: "p", description: "LOJA AZUL", amount_cents: -12_00, category:),
        have_attributes(external_id: "novo", occurred_on: Date.current, category:)
      ])
    end

    it "notices what is gone, and that it came back" do
      sync({ bank_account => [transaction("c", "PADARIA", -5, on: 5.days.ago.to_date), transaction("a", "LOJA", -10)] })
      entry = Entry.find_by!(external_id: "b")
      expect(entry.missing_since).to be_present
      expect(entry).not_to be_gone

      travel 4.days
      sync({ bank_account => [transaction("c", "PADARIA", -5, on: 9.days.ago.to_date), transaction("a", "LOJA", -10, on: 4.days.ago.to_date)] })
      expect(entry.reload).to be_gone

      sync({ bank_account => [transaction("b", "BAR", -20, on: 5.days.ago.to_date)] })
      expect(entry.reload).to have_attributes(missing_since: nil, category:)
    end

    it "takes nothing as gone when the bank shows nothing" do
      sync({ bank_account => [] })

      expect(Entry.where.not(missing_since: nil)).to be_empty
    end
  end

  it "goes on with the account that came from Organizze, or from a connection that was removed" do
    category = create(:category)
    old = create(:account, name: "Conta Um", review_since: nil)
    create(:account, name: "Outra")
    kept = create(:entry, :confirmed, account: old, description: "LOJA", organizze_id: "9", category:)
    older = create(:entry, :confirmed, account: old, occurred_on: 1.year.ago)

    sync({ bank_account => [transaction("a", "LOJA 12", -10, on: 1.day.ago.to_date)] })

    expect(old.reload).to have_attributes(external_id: "conta", name: "Conta Um", bank_connection: connection, review_since: Date.current.beginning_of_month)
    expect(kept.reload).to have_attributes(external_id: "a", description: "LOJA 12", organizze_id: "9", category:)
    expect(older.reload.account).to eq(old)
    expect(Entry.count).to eq(2)
  end

  it "knows the account from Organizze by who got each transfer, where Nubank says more than the name" do
    old = create(:account, name: "Conta Nubank")
    names = %w[Ana Bia Caio]
    names.each { create(:entry, :confirmed, account: old, description: it, amount_cents: -10_00, organizze_id: it) }

    sync({ bank_account => names.map { transaction(it, "Transferência enviada pelo Pix|#{it.upcase}", -10) } })

    expect(Account.sole).to eq(old)
    expect(Entry.confirmed.pluck(:external_id)).to match_array(names)
    expect(Entry.count).to eq(3)
  end

  describe "when it can't" do
    it "says what is wrong and keeps what there was" do
      sync({ bank_account => [transaction("a", "LOJA", -10)] })

      expect(sync({ bank_account => [transaction("a", "LOJA", -10)] }, status: "LOGIN_ERROR")).to be(false)
      expect(connection.problem).to eq("reauthorize")
      sync({}, status: "OUTDATED")
      expect(connection.problem).to eq("delayed")

      { 404 => "not_found", 400 => "not_found", 401 => "credentials", 403 => "credentials", 500 => "unavailable" }.each do |code, problem|
        stub_request(:get, "#{PluggyHelpers::PLUGGY}/items/#{id}").to_return(status: code)
        expect(connection.sync).to be(false)
        expect(connection.problem).to eq(problem)
      end
      stub_request(:get, "#{PluggyHelpers::PLUGGY}/items/#{id}").to_timeout
      connection.sync
      expect(connection.problem).to eq("unavailable")
      expect(Entry.count).to eq(1)
    end

    it "tells wrong credentials, and the ones a backup doesn't bring" do
      stub_pluggy_auth(status: 400)
      expect { connection.sync }.to change(connection, :problem).to("credentials")

      connection.bank_access.update_columns(client_id: nil)
      connection.update!(status: nil)
      expect { connection.sync }.to change(connection, :problem).to("credentials")
    end

    it "changes nothing when it fails halfway" do
      stub_bank(id, { bank_account => [transaction("a", "LOJA", -10)], bank_card => [] })
      stub_request(:get, "#{PluggyHelpers::PLUGGY}/bills?accountId=cartao").to_return(status: 503)

      expect(connection.sync).to be(false)
      expect(Account.count).to eq(0)
    end

    it "saves everything the bank has or nothing" do
      stub_bank(id, { bank_account => [transaction("a", "LOJA", -10)], bank_card => [transaction("b", "BAR", 5, card: {}, date: nil)] })

      expect { connection.sync }.to raise_error(ActiveRecord::RecordInvalid)
      expect(Account.count).to eq(0)
    end
  end

  it "goes on to the next bank when what one sends can't be read" do
    stub_pluggy_auth
    stub_request(:get, "#{PluggyHelpers::PLUGGY}/items/#{connection.item_id}").to_raise(Net::HTTPBadResponse)
    other = create(:bank_connection)
    stub_bank(other.item_id, { bank_account => [transaction("a", "LOJA", -10)] })

    described_class.refresh_all
    expect(connection.reload.problem).to eq("unavailable")
    expect(Entry.count).to eq(1)
  end

  it "reads everything every hour only if the bank has something new" do
    stub_bank(id, { bank_account => [] }, updated_at: 1.hour.ago)
    2.times { described_class.refresh_all }
    accounts = "#{PluggyHelpers::PLUGGY}/accounts?itemId=#{id}"
    expect(WebMock).to have_requested(:get, accounts).once

    stub_item(id, updated_at: nil)
    connection.reload.refresh
    stub_item(id, updated_at: Time.current)
    connection.refresh
    expect(WebMock).to have_requested(:get, accounts).twice
  end
end
