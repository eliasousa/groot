# frozen_string_literal: true

# The owner's word that a bill was paid in a month, for what is paid where the app doesn't see.
class PayableSettlement < ApplicationRecord
  belongs_to :payable
end
