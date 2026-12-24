# frozen_string_literal: true

# Where the owner kept their entries before. It is only read, once, to bring the categories and what they were used for.
module Organizze
  class Unavailable < StandardError; end

  # The e-mail or the token is wrong.
  class Unauthorized < StandardError; end
end
