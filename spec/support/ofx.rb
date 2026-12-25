# frozen_string_literal: true

module OfxHelpers
  # A statement in the older format, which is the one most banks export. Each transaction is what its tags say.
  def ofx(*transactions, account: "12345-6")
    list = transactions.map { |tags| "<STMTTRN>\n#{tags.map { |tag, text| "<#{tag}>#{text}" }.join("\n")}\n</STMTTRN>" }
    <<~OFX
      OFXHEADER:100
      DATA:OFXSGML
      ENCODING:USASCII
      CHARSET:1252

      <OFX>
      <BANKMSGSRSV1><STMTTRNRS><STMTRS>
      <CURDEF>BRL
      <BANKACCTFROM>
      <BANKID>0001
      <ACCTID>#{account}
      <ACCTTYPE>CHECKING
      </BANKACCTFROM>
      <BANKTRANLIST>
      <DTSTART>20261201
      #{list.join("\n")}
      </BANKTRANLIST>
      </STMTRS></STMTTRNRS></BANKMSGSRSV1>
      </OFX>
    OFX
  end

  def ofx_transaction(id, memo, amount, day, **)
    { TRNTYPE: "OTHER", DTPOSTED: "#{day.delete("-")}120000[-3:BRT]", TRNAMT: amount, FITID: id, MEMO: memo, ** }
  end

  def ofx_upload(content) = Rack::Test::UploadedFile.new(StringIO.new(content), "application/x-ofx", original_filename: "extrato.ofx")
end

RSpec.configure do |config|
  config.include OfxHelpers
end
