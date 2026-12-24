# frozen_string_literal: true

# What is encrypted in the database, such as the bank credentials, can only be read with this installation's secret.
Rails.application.config.active_record.encryption.merge!(
  primary_key: Rails.application.secret_key_base,
  key_derivation_salt: "groot"
)
