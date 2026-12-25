# frozen_string_literal: true

require "rails_helper"

RSpec.describe Ofx::Statement do
  def entries(content) = described_class.new(content).entries

  def amount(text, **) = entries(ofx(ofx_transaction("1", "LOJA", text, "2026-12-03", **))).sole.amount_cents

  it "reads the older format, where tags don't close" do
    statement = described_class.new(ofx(ofx_transaction("1", "MERCADO  BOM", "-32.50", "2026-12-03"), ofx_transaction("2", "SALARIO", "1200.00", "2026-12-05")))

    expect(statement.entries.map { [it.description, it.amount_cents, it.occurred_on, it.counted_on] }).to eq([
      ["MERCADO BOM", -32_50, Date.new(2026, 12, 3), Date.new(2026, 12, 3)], ["SALARIO", 1_200_00, Date.new(2026, 12, 5), Date.new(2026, 12, 5)]
    ])
    expect(statement.account_keys.sole).not_to include("12345")
  end

  it "reads the newer one, which is XML, and a card" do
    xml = <<~XML
      <?xml version="1.0"?><OFX><CREDITCARDMSGSRSV1><CCSTMTTRNRS><CCSTMTRS><CCACCTFROM><ACCTID>abc</ACCTID></CCACCTFROM><BANKTRANLIST>
      <STMTTRN><TRNTYPE>DEBIT</TRNTYPE><DTPOSTED>20261203</DTPOSTED><TRNAMT>-5</TRNAMT><FITID>1</FITID><NAME>P&amp;B</NAME></STMTTRN><STMTTRN><DTPOSTED>20261204</DTPOSTED><TRNAMT>7</TRNAMT></STMTTRN>
      </BANKTRANLIST></CCSTMTRS></CCSTMTTRNRS></CREDITCARDMSGSRSV1></OFX>
    XML

    expect(entries(xml).map { [it.description, it.amount_cents] }).to eq([["P&B", -5_00], ["Sem descrição", 7_00]])
    expect(described_class.new(xml).account_keys.size).to eq(1)
  end

  it "reads the amount however the bank writes it" do
    expect(["-32,50", "- 1.234,56", "+1,234.56", "32.5000", "7,"].map { amount(it) }).to eq([-32_50, -1_234_56, 1_234_56, 32_50, 7_00])
    expect(amount("10.00", TRNTYPE: "DEBIT")).to eq(-10_00)
    expect(amount("-10.00", TRNTYPE: "DEBIT")).to eq(-10_00)
    expect(entries(ofx(ofx_transaction("1", "AVISO", "0.00", "2026-12-03")))).to be_empty
  end

  it "says who it was once, from the name and the memo" do
    texts = [["PIX", "PIX ANA"], ["PIX ANA", "PIX"], ["PIX", "ANA"], ["", "ANA"]]
    transactions = texts.map { |name, memo| ofx_transaction("1", memo, "-1", "2026-12-03", NAME: name) }

    expect(entries(ofx(*transactions)).map(&:description)).to eq(["PIX ANA", "PIX ANA", "PIX ANA", "ANA"])
  end

  it "reads accents in both encodings" do
    content = ofx(ofx_transaction("1", "PÃO", "-1", "2026-12-03"))

    expect([content, content.encode("Windows-1252")].map { entries(it.b).sole.description }).to eq(%w[PÃO PÃO])
  end

  it "refuses what it can't read" do
    expect { described_class.new("Data;Valor") }.to raise_error(Ofx::Unreadable)
    expect { amount("dez") }.to raise_error(Ofx::Unreadable)
    expect { entries(ofx(ofx_transaction("1", "LOJA", "-1", "2026-13-03"))) }.to raise_error(Ofx::Unreadable)
  end
end
