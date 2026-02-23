class CreateBrokerAccounts < ActiveRecord::Migration[8.1]
  def change
    create_table :broker_accounts do |t|
      t.string :broker_type, null: false
      t.string :name, null: false
      t.string :status, null: false, default: "disconnected"

      # Encrypted credentials (stored as ciphertext columns)
      t.text :api_key_ciphertext
      t.text :api_secret_ciphertext
      t.text :access_token_ciphertext
      t.text :refresh_token_ciphertext
      t.datetime :token_expires_at

      # Extra per-broker fields (TOTP secret, client ID, PIN, etc.)
      t.jsonb :extra_credentials, null: false, default: {}

      # Metadata
      t.string :user_id   # for future multi-user support
      t.datetime :last_synced_at

      t.timestamps
    end

    add_index :broker_accounts, :broker_type
    add_index :broker_accounts, :status
  end
end
