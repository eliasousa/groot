# frozen_string_literal: true

require "rails_helper"

RSpec.describe BankAccess do
  let(:ids) { Array.new(2) { SecureRandom.uuid } }

  it "keeps the secret unreadable in the database" do
    access = create(:bank_access, client_secret: "segredo")

    expect(described_class.lease_connection.select_value("SELECT client_secret FROM bank_accesses")).not_to include("segredo")
    access.update!(client_secret: "")
    expect(access.reload.client_secret).to eq("segredo")
  end

  it "keeps what opens an account out of the log" do
    typed = {
      bank_access: { client_id: "aberto", client_secret: "aberto", item_ids: "aberto" }, organizze_import: { email: "aberto", token: "aberto" }
    }
    filter = ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters)

    expect(filter.filter(typed).to_s).not_to include("aberto")
  end

  it "connects what is listed, and lets go of the rest without losing what it brought" do
    access = create(:bank_access, item_ids: "#{ids.first}\n #{ids.last.upcase}")
    expect(access.bank_connections.map(&:item_id)).to eq(ids)
    account = create(:account, bank_connection: access.bank_connections.first)

    access.update!(item_ids: ids.last)
    expect(access.bank_connections.map(&:item_id)).to eq([ids.last])
    expect(access.item_ids).to eq(ids.last)
    expect(account.reload.bank_connection).to be_nil
  end

  it "refuses connections that aren't, or that are someone else's" do
    create(:bank_access, item_ids: ids.first)

    expect(build(:bank_access, item_ids: "abc")).not_to be_valid
    expect(build(:bank_access, item_ids: ids.first)).not_to be_valid
    expect(build(:bank_access, client_id: "abc")).not_to be_valid
    expect(described_class.new(item_ids: ids.last).tap(&:validate).errors.attribute_names).to include(:name, :client_secret)
  end
end
