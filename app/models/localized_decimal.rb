# frozen_string_literal: true

# A number typed the way people write it: "1.200,50", "0,004", "R$ 40", or "48.20" from a phone keyboard that only
# offers a dot. Three digits after a dot are thousands, unless the number starts with a zero. Anything else is nil,
# and WrittenNumberValidator reports it.
class LocalizedDecimal < ActiveModel::Type::Decimal
  THOUSANDS = /\A[1-9]\d{0,2}(?:\.\d{3})+(?:,\d+)?\z/
  PLAIN = /\A\d+(?:[.,]\d+)?\z/

  private

  def cast_value(value)
    return super unless value.is_a?(String)

    number = parse(value)
    super(number) if number
  end

  def parse(value)
    digits = value.gsub(/(?:US|R)\$|\s/, "")
    decimal = if digits.match?(THOUSANDS) then digits.delete(".").tr(",", ".")
              elsif digits.match?(PLAIN) then digits.tr(",", ".")
              end
    decimal.to_d if decimal && decimal[/\.(\d+)/, 1].to_s.length <= scale
  end
end
