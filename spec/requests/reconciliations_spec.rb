# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Checking what was typed" do
  before { travel_to Time.zone.local(2026, 12, 10, 12) }

  let(:card) { create(:account, :card, name: "Cartão Um") }

  def file(content, name) = Rack::Test::UploadedFile.new(StringIO.new(content), "application/octet-stream", original_filename: name)

  def check(content, name: "fatura.csv", account: card, **)
    post reconciliation_path, params: { reconciliation_upload: { file: (file(content, name) if content), account_id: account&.id, ** } }
    expect(response).to have_http_status(:unprocessable_content)
  end

  def errors = page.css("main form p[id$=-error]").map { it.text.squish }

  def groups = page.css("main section").to_h { [it.at_css("h2").text.squish, it.css("li p:first-child").map { |name| name.text.squish }] }

  it "asks first for an account with no bank" do
    create(:account, bank_connection: create(:bank_connection))
    get new_reconciliation_path
    expect(response).to redirect_to(new_account_path(for: "reconciliation"))

    post accounts_path, params: { for: "reconciliation", account: { name: "Cartão Um", kind: "card" } }
    expect(response).to redirect_to(new_reconciliation_path(account: Account.last.id))
    follow_redirect!
    expect(page.css("#reconciliation_upload_account_id option").map(&:text)).to eq(["Cartão Um"])
  end

  it "says what is wrong with the file" do
    create(:account)
    check(nil, account: nil)
    expect(errors).to eq(["Escolha a fatura ou o extrato que você baixou do banco.", "Escolha de qual conta ou cartão é o arquivo."])
    check("nada")
    expect(errors).to match([/\ANão deu para achar a data e o valor/])
    check(pdf("nada"))
    expect(errors).to match([/\ANão deu para achar nenhum lançamento/])
    check(file_fixture("fatura_com_senha.pdf").binread, password: "1")
    expect(errors).to match([/\AEste PDF só abre com a senha certa/])
    check("<OFX>#{"<STMTTRN><TRNAMT>x</STMTTRN>"}")
    expect(errors).to match([/\ANão foi possível ler este arquivo/])

    other = create(:account, name: "Conta Dois")
    Ofx::Import.new(file: ofx_upload(ofx(ofx_transaction("1", "LOJA", "-1.00", "2026-12-01"))), account_id: other.id).run
    check(ofx(ofx_transaction("1", "LOJA", "-1.00", "2026-12-01")))
    expect(errors).to eq(["Este arquivo é de Conta Dois. Escolha essa conta e tente de novo."])
  end

  it "shows what doesn't match in a bill and adjusts what is chosen" do
    fair = create(:entry, :confirmed, account: card, description: "Feira", amount_cents: -45_90, occurred_on: Date.new(2026, 11, 20))
    extra = create(:entry, :confirmed, account: card, description: "Cinema", occurred_on: Date.new(2026, 11, 21), repeat_day: 21, repeats_on: Date.new(2026, 12, 21))
    create(:entry, :confirmed, account: card, description: "TARIFA", occurred_on: Date.new(2026, 12, 2), ofx_id: "a")
    check("date,title,amount\n2026-11-12,Mercado,10.00\n2026-11-20,Feira Livre,49.50\n2026-11-25,Pagamento recebido,-900.00\n2026-12-03,Loja 2/5,30.00\n")

    expect(page.at_css("h1 + p").text).to eq("De 12/11 a 03/12 · nenhum lançamento bate")
    expect(groups.keys).to eq(["Faltam no Groot 3", "Valor diferente 1", "Só no Groot 2"])
    expect(page.css("input[name='missing[]']").map { [it["aria-label"], it["checked"].present?] }).
      to eq([["Lançar Mercado", true], ["Lançar Pagamento recebido", false], ["Lançar Loja", true]])
    expect(page.at_css("input[name='different[]']").ancestors("li").first.text.squish).to include("R$ 45,90", "R$ 49,50", "No arquivo: Feira Livre · 20/11")
    expect(page.at_css("input[name='extra[]']")["checked"]).to be_nil
    expect(page.at_css("input[name='extra[]']").ancestors("li").first.text).to include("Se remover, ele para de se repetir")

    patch reconciliation_path, params: {
      rows_token: page.at_css("input[name=rows_token]")["value"], missing: [page.at_css("input[name='missing[]']")["value"]],
      different: [page.at_css("input[name='different[]']")["value"]], extra: [extra.id]
    }
    expect(response).to redirect_to(review_path)
    expect(flash[:notice]).to eq("3 ajustes feitos em Cartão Um.")
    expect(fair.reload.amount_cents).to eq(-49_50)
    expect(Entry.pluck(:description)).to contain_exactly("Feira", "TARIFA", "Mercado")
  end

  it "only shows what wasn't typed here" do
    create(:entry, :confirmed, account: card, description: "TARIFA", occurred_on: Date.new(2026, 11, 20), ofx_id: "a")
    check("date,title,amount\n2026-11-12,Mercado,10.00\n2026-11-28,Feira,20.00\n")

    expect(page.css("input[name='extra[]']")).to be_empty
    expect(groups["Só no Groot 1"]).to eq(["TARIFA"])
    expect(page.text).to include("Não foi digitado aqui, então não dá para remover")
  end

  it "says that everything matches, and that nothing changed" do
    create(:entry, :confirmed, account: card, description: "Mercado", occurred_on: Date.new(2026, 11, 12))
    check("date,title,amount\n2026-11-12,Mercado,10.00\n")
    expect(page.text).to include("1 lançamento bate", "Tudo certo")

    check("date,title,amount\n2026-11-12,Mercado,10.00\n2026-11-13,Feira,20.00\n")
    token = page.at_css("input[name=rows_token]")["value"]
    patch reconciliation_path, params: { rows_token: token }
    expect(response).to redirect_to(entries_path)
    expect(flash[:notice]).to eq("Nada mudou em Cartão Um.")
    travel 2.days
    patch reconciliation_path, params: { rows_token: token }
    expect(response).to redirect_to(new_reconciliation_path)
    expect(flash[:alert]).to eq("Essa conferência venceu. Escolha o arquivo de novo.")
  end

  it "asks which column is the amount, keeping the file" do
    check("data;loja;valor;valor original\n12/11/2026;Mercado;10,00;12,00\n")
    expect(page.css("#reconciliation_upload_amount_column option").map(&:text)).to eq(["valor · 10,00", "valor original · 12,00"])

    check(nil, amount_column: 3, file_token: page.at_css("#reconciliation_upload_file_token")["value"])
    expect(page.at_css("input[name='missing[]']").ancestors("li").first.text.squish).to include("R$ 12,00")
  end

  it "leaves out of a PDF bill the installments still to come, and warns when it doesn't add up" do
    lines = ["Total da fatura R$ 145,90", "12/11/2026 MERCADO 45,90", "13/09/2026 LOJA 03/10 100,00", "13/09/2026 LOJA 04/10 100,00", "14/11/2026 PAGAMENTO 70,00"]
    check(pdf(*lines), name: "fatura.pdf")
    expect(groups.values.first).to eq(["MERCADO", "LOJA", "PAGAMENTO"])
    expect(page.text).to include("parcela 3/10", "compra em 13/09")
    expect(page.css("[role=alert]")).to be_empty

    check(pdf(*lines, "15/11/2026 BAR 1,00"), name: "fatura.pdf")
    expect(page.at_css("[role=alert]").text.squish).to include("A soma do que foi lido, R$ 146,90")
  end

  it "reads the statement of an account and the OFX of a card" do
    account = create(:account)
    check("Data;Descrição;Valor\n12/11/2026;Salário;5.000,00\n13/11/2026;Luz 1/3;-90,00\n", account:)
    expect(groups.values.first).to eq(["Salário", "Luz 1/3"])
    check(ofx(ofx_transaction("1", "LUZ", "-90.00", "2026-11-13")), account:)
    expect(groups.values.first).to eq(["LUZ"])
    check(ofx(ofx_transaction("1", "LOJA - Parcela 1/3", "-90.00", "2026-11-13")))
    expect(page.text).to include("parcela 1/3")
  end

  it "takes what a card bought as going out, even from a bank that already writes it so" do
    check("date,title,amount\n2026-11-12,Mercado 12/11,-10.00\n2026-11-13,Feira,-20.00\n2026-11-14,Estorno,5.00\n")

    expect(page.css("main li").map { it.text.squish[/\+?R\$ [\d,]+/] }).to eq(["R$ 10,00", "R$ 20,00", "+R$ 5,00"])
    expect(page.text).not_to include("parcela")
  end
end
