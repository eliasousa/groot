# frozen_string_literal: true

# The file most banks export a statement in, for who doesn't connect them.
module Ofx
  # It isn't an OFX file, or there is something in it that can't be read.
  class Unreadable < StandardError; end
end
