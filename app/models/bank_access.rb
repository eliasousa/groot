# frozen_string_literal: true

# One person's Pluggy Passport. Each one in the family has their own, because it only reads the accounts of who owns it.
class BankAccess < ApplicationRecord
  UUID = /\h{8}-\h{4}-\h{4}-\h{4}-\h{12}/

  has_many :bank_connections, -> { order(:id) }, dependent: :destroy, inverse_of: :bank_access

  encrypts :client_secret

  normalizes :name, with: -> { it.squish }
  normalizes :client_id, :client_secret, with: -> { it.strip.presence }

  attr_writer :item_ids

  validates :name, presence: true
  validates :client_id, format: { with: /\A#{UUID}\z/ }, unless: :sample?
  validates :client_secret, presence: true, unless: :sample?
  validate :connections_are_known, if: :item_ids_typed?

  after_save :connect, if: :item_ids_typed?

  # The secret never goes back to the screen, so leaving it blank keeps the one there is.
  def client_secret=(value)
    super if value.present? || new_record?
  end

  def item_ids
    @item_ids || bank_connections.map(&:item_id).join("\n")
  end

  # Without credentials after a backup is restored, since they are never in it.
  def ready?
    sample? || (client_id.present? && client_secret.present?)
  end

  def pluggy
    @pluggy ||= sample? ? Pluggy::Sample.new : Pluggy::Client.new(client_id, client_secret)
  end

  private

  def item_ids_typed? = !@item_ids.nil?

  def typed_item_ids = @item_ids.scan(UUID).map(&:downcase).uniq

  def connections_are_known
    return errors.add(:item_ids, :blank) if typed_item_ids.empty?

    taken = BankConnection.where(item_id: typed_item_ids).where.not(bank_access_id: id)
    errors.add(:item_ids, :taken) if taken.exists?
  end

  # A connection that is no longer listed goes, and what it brought stays.
  def connect
    bank_connections.where.not(item_id: typed_item_ids).destroy_all
    typed_item_ids.each { bank_connections.find_or_create_by!(item_id: it) }
    bank_connections.reset
  end
end
