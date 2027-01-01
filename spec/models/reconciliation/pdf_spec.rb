# frozen_string_literal: true

require "rails_helper"

RSpec.describe Reconciliation::Pdf do
  before { travel_to Time.zone.local(2027, 1, 5, 12) }

  def read(*lines, card: true)
    described_class.new(pdf(*lines), card:).entries.map { [it.occurred_on.iso8601, it.description, it.amount_cents] }
  end

  it "reads the lines of a bill, however its bank writes them" do
    expect(read(
      "FULANA DE TAL                  Vencimento 10/12/2026  Total da fatura R$ 1.345,40",
      "TRANSAÇÕES DE 05 NOV A 05 DEZ   R$ 1.345,40",
      "05/11     MERCADO BOM                R$ 1.245,90",
      "07 NOV    •••• 1234   Padaria São João    R$ 9,50",
      "12 de nov. 2026   Farmácia 24h    -   R$ 45,90",
      "13/11 14/11 LOJA (CENTRO) 03/10 SP     100,00",
      "14/11     PAGAMENTO EFETUADO         900,00-",
      "14/11     PAGAMENTO ON LINE    -     + R$ 30,00",
      "15/11     AMAZON  US$ 10,00       55,00",
      "16/11     99 TAXI                    20,00",
      "31/02     DIA QUE NÃO EXISTE         20,00",
      "17/11     Limite disponível          5.000,00"
    )).to eq([
      ["2026-11-05", "MERCADO BOM", 1_245_90], ["2026-11-07", "Padaria São João", 9_50], ["2026-11-12", "Farmácia 24h", -45_90],
      ["2026-11-13", "LOJA (CENTRO) 03/10 SP", 100_00], ["2026-11-14", "PAGAMENTO EFETUADO", -900_00],
      ["2026-11-14", "PAGAMENTO ON LINE", 30_00], ["2026-11-15", "AMAZON", 55_00],
      ["2026-11-16", "99 TAXI", 20_00]
    ])
  end

  it "reads two columns, and takes the year from the days that have it" do
    expect(read(
      "Vencimento 10/01/2026",
      "15/11  POSTO SUL     200,00        18/12   RESTAURANTE           150,00",
      "03/01  FARMACIA      49,50         20/12   HOTEL MAR             600,00"
    )).to eq([
      ["2025-11-15", "POSTO SUL", 200_00], ["2025-12-18", "RESTAURANTE", 150_00], ["2026-01-03", "FARMACIA", 49_50], ["2025-12-20", "HOTEL MAR", 600_00]
    ])
  end

  it "takes the amount and not the balance of a statement, which has to say what came in" do
    expect(read("20/12/2026 PIX MARIA -50,00 1.234,00", "21/12/2026 SALARIO 5.000,00 6.234,00", card: false)).
      to eq([["2026-12-20", "PIX MARIA", -50_00], ["2026-12-21", "SALARIO", 5_000_00]])
    expect { read("20/12/2026 PIX MARIA 50,00", card: false) }.to raise_error(Reconciliation::Unreadable, "no_direction")
    expect(read("nada", card: false)).to be_empty
  end

  it "knows if what it read is what the bill adds up to" do
    bill = described_class.new(pdf("Total R$ 30,00", "20/12 UM 10,00", "21/12 DOIS 20,00"), card: true)

    expect([30_00, 20_00, 31_00].map { bill.adds_up_to?(it) }).to eq([true, false, false])
  end

  it "opens one with a password, and refuses what isn't a PDF" do
    locked = file_fixture("fatura_com_senha.pdf").binread

    expect(described_class.new(locked, card: true, password: "123456").entries.map(&:description)).to eq(["MERCADO BOM", "LOJA AZUL 03/10"])
    expect { described_class.new(locked, card: true) }.to raise_error(Reconciliation::Unreadable, "password")
    expect { described_class.new("%PDF-1.4 nada", card: true) }.to raise_error(Reconciliation::Unreadable, "unreadable")
  end
end
