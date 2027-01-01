# frozen_string_literal: true

require "rails_helper"

RSpec.describe Reconciliation::Csv do
  def read(text, **) = described_class.new(text, **).entries.map { [it.occurred_on.iso8601, it.description, it.amount_cents] }

  it "finds the columns in the files of different banks" do
    expect(read("date,title,amount\n2026-11-12,Mercado Bom,45.9\n2026-11-13,\"Loja, a azul\",100\n")).
      to eq([["2026-11-12", "Mercado Bom", 45_90], ["2026-11-13", "Loja, a azul", 100_00]])

    expect(read(<<~CSV)).to eq([["2026-11-12", "FULANO", -50_00], ["2026-11-13", "EMPRESA", 1_234_56]])
      Extrato Conta Corrente
      Conta ;1234567
      Período ;01/11/2026 a 30/11/2026

      Data Lançamento;Histórico;Descrição;Valor;Saldo
      12/11/2026;Pix enviado;FULANO;-50,00;1.000,00
      13/11/2026;Pix recebido;EMPRESA;1.234,56;2.234,56
    CSV

    expect(read(<<~CSV)).to eq([["2026-11-12", "MAGAZINE 1/3", 45_90], ["2026-11-13", "PADARIA", 9_50]])
      Data de Compra;Nome no Cartão;Final do Cartão;Categoria;Descrição;Parcela;Valor (em US$);Cotação (em R$);Valor (em R$)
      12/11/2026;ANA;1234;Casa;MAGAZINE;1/3;0;0;45,90
      13/11/2026;ANA;1234;Casa;PADARIA;Única;0;0;9,50
    CSV
  end

  it "understands what went out by its column, by a word or by a letter" do
    expect(read("Data;Histórico;Crédito (R$);Débito (R$);Saldo (R$)\n12/11/26;PIX;;50,00;10,00\n13/11/26;SALARIO;5.000,00;;5.010,00\n")).
      to eq([["2026-11-12", "PIX", -50_00], ["2026-11-13", "SALARIO", 5_000_00]])
    expect(read("Data,Detalhes,Valor,Tipo\n12/11/2026,PIX,\"50,00\",Saída\n13/11/2026,SALARIO,\"5.000,00\",Entrada\n").map(&:last)).to eq([-50_00, 5_000_00])
    expect(read("12/11/2026\tPIX\t50,00 D\n13/11/2026\tSALARIO\t5.000,00 C\n").map(&:last)).to eq([-50_00, 5_000_00])
  end

  it "reads what has no names, in another encoding, leaving out what has no amount or no such day" do
    text = "12/11/2026;PÃO;1;50,00\n00/00/0000;SALDO;1;10,00\n13/11/2026;LUZ;1;0,00\n14/11/2026;ÁGUA;1;3,00\n"

    expect(read(text.encode(Encoding::Windows_1252).b)).to eq([["2026-11-12", "PÃO", 50_00], ["2026-11-14", "ÁGUA", 3_00]])
    expect(read("2026-11-12;5,00\n")).to eq([["2026-11-12", "Sem descrição", 5_00]])
  end

  it "asks which column is the amount when there is more than one" do
    text = "data;loja;valor;valor original\n12/11/2026;UM;10,00;12,00\n"

    expect { read(text) }.to raise_error(Reconciliation::Csv::Doubt) { expect(it.columns).to eq([[2, "valor · 10,00"], [3, "valor original · 12,00"]]) }
    expect(read(text, amount_column: "3")).to eq([["2026-11-12", "UM", 12_00]])
    expect { read(text, amount_column: "0") }.to raise_error(Reconciliation::Csv::Doubt)
  end

  it "refuses what has no day or no amount" do
    ["", "a;b\n1;2\n", "12/11/2026;loja;12\n", "\"a;b\n12"].each do |text|
      expect { read(text) }.to raise_error(Reconciliation::Unreadable, "no_columns")
    end
  end
end
