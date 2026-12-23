# frozen_string_literal: true

# Reports what was typed in a LocalizedDecimal attribute and isn't a number. Blank is up to each record.
class WrittenNumberValidator < ActiveModel::EachValidator
  def validate_each(record, attribute, value)
    return if record.public_send(:"#{attribute}_before_type_cast").blank?

    if value.nil?
      record.errors.add(attribute, :not_written_number, count: record.class.type_for_attribute(attribute).scale)
    elsif options[:positive] && !value.positive?
      record.errors.add(attribute, :not_positive)
    end
  end
end
