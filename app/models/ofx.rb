# frozen_string_literal: true

# The file most banks export a statement in, for who doesn't connect them.
module Ofx
  # It isn't an OFX file, or there is something in it that can't be read.
  class Unreadable < StandardError; end

  # Many files don't use the encoding they say they do.
  def self.decode(data)
    text = data.dup.force_encoding(Encoding::UTF_8)
    return text if text.valid_encoding?

    text.force_encoding(Encoding::Windows_1252).encode(Encoding::UTF_8, invalid: :replace, undef: :replace)
  end
end
