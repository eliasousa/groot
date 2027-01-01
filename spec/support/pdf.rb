# frozen_string_literal: true

# A PDF with these lines of text, each where a bank would print it.
module PdfHelpers
  def pdf(*lines)
    text = lines.each_with_index.map do |line, index|
      "BT /F1 8 Tf 20 #{800 - (index * 14)} Td (#{line.gsub(/[()\\]/) { "\\#{it}" }}) Tj ET"
    end.join("\n").encode(Encoding::Windows_1252).b
    objects = [
      "<< /Type /Catalog /Pages 2 0 R >>", "<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
      "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Contents 4 0 R /Resources << /Font << /F1 5 0 R >> >> >>",
      "<< /Length #{text.bytesize} >>\nstream\n".b + text + "\nendstream".b,
      "<< /Type /Font /Subtype /Type1 /BaseFont /Courier /Encoding /WinAnsiEncoding >>"
    ]
    file = "%PDF-1.4\n".b
    places = objects.each_with_index.map { |object, index| file.bytesize.tap { file << "#{index + 1} 0 obj\n".b << object.b << "\nendobj\n".b } }
    table = places.map { format("%010d 00000 n \n", it) }.join
    file << "xref\n0 #{objects.size + 1}\n0000000000 65535 f \n#{table}trailer\n<< /Size #{objects.size + 1} /Root 1 0 R >>\n" \
            "startxref\n#{file.bytesize}\n%%EOF\n".b
  end
end

RSpec.configure do |config|
  config.include PdfHelpers
end
