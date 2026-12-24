# frozen_string_literal: true

# A bank someone authorized in Pluggy Passport, with its accounts and cards.
class BankConnection < ApplicationRecord
  # What to do about each one is said in the locale file. The first two need the owner, and the rest may pass.
  PROBLEMS = %w[credentials reauthorize not_found delayed unavailable].freeze

  belongs_to :bank_access
  has_many :accounts, dependent: :nullify, inverse_of: :bank_connection

  validates :item_id, presence: true, uniqueness: true

  scope :with_problem, -> { where(status: PROBLEMS).includes(:bank_access) }

  # Whether the bank answered. What it had before stays either way.
  def self.sync_all
    includes(:bank_access).map(&:sync).all?
  end

  def self.refresh_all
    includes(:bank_access).each(&:refresh)
  end

  def self.last_updated_at = minimum(:bank_updated_at)

  # Reads everything again.
  def sync
    read { Sync.new(self, it).run }
  end

  # Only reads everything if the bank has something newer than the last time.
  def refresh
    read { |item| Sync.new(self, item).run if checked_at.nil? || newer?(item) }
  end

  def problem
    status if PROBLEMS.include?(status)
  end

  def name
    bank_name || I18n.t("bank_connections.unnamed")
  end

  private

  def read
    raise Pluggy::Unauthorized unless bank_access.ready?

    item = bank_access.pluggy.item(item_id)
    yield item
    update!(checked_at: Time.current, status: status_of(item), bank_name: bank_name_in(item),
            bank_updated_at: item["lastUpdatedAt"], consent_expires_at: item["consentExpiresAt"])
    problem.nil?
  rescue Pluggy::Unauthorized then fail_with("credentials")
  rescue Pluggy::NotFound then fail_with("not_found")
  rescue Pluggy::Unavailable => error
    Rails.logger.warn("Bank not updated: #{error.message}")
    fail_with("unavailable")
  end

  # Through Pluggy Passport every bank has the name of Passport, so it goes by its main account.
  def bank_name_in(item)
    name = item.dig("connector", "name")
    name == "MeuPluggy" ? accounts.in_order.first&.name : name
  end

  def fail_with(status)
    update!(status:)
    false
  end

  def newer?(item)
    item["lastUpdatedAt"].present? && Time.iso8601(item["lastUpdatedAt"]).to_i != bank_updated_at.to_i
  end

  def status_of(item)
    case item["status"]
    when "LOGIN_ERROR", "WAITING_USER_INPUT", "WAITING_USER_ACTION" then "reauthorize"
    when "OUTDATED" then "delayed"
    else "updated"
    end
  end
end
