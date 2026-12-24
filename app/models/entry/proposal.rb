# frozen_string_literal: true

# The category proposed for an entry, how sure the app is, and why.
#
# The reasons are :card_name and :name (`uses` of the last `of` times), :card (`uses` of its `of` purchases), :transfer,
# :bill_payment, :guess and :none.
class Entry::Proposal < Data.define(:category, :group, :reason, :uses, :of)
  GROUPS = %w[certain suggested new].freeze

  def initialize(category:, group:, reason:, uses: 0, of: 0) = super

  def certain? = group == "certain"

  def new? = group == "new"
end
