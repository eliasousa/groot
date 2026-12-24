# frozen_string_literal: true

# A card's bill that already closed.
class Bill < ApplicationRecord
  belongs_to :account
end
