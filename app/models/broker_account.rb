class BrokerAccount < ApplicationRecord
  BROKER_TYPES = %w[zerodha upstox angel_one fyers dhan].freeze
  STATUSES = %w[disconnected connecting connected error].freeze

  encrypts :api_key
  encrypts :api_secret
  encrypts :access_token
  encrypts :refresh_token

  enum :broker_type, BROKER_TYPES.index_by(&:itself), prefix: :broker
  enum :status, STATUSES.index_by(&:itself)

  validates :broker_type, presence: true, inclusion: { in: BROKER_TYPES }
  validates :name, presence: true
  validates :status, presence: true, inclusion: { in: STATUSES }

  def adapter
    Brokers::AdapterFactory.for(self)
  end

  # Dhan stores client_id in the extra_credentials JSONB column
  def dhan_client_id
    extra_credentials["client_id"]
  end

  def connected?
    status == "connected" && token_valid?
  end

  def token_valid?
    return false if token_expires_at.nil?
    token_expires_at > Time.current
  end

  def display_name
    "#{name} (#{broker_type.humanize})"
  end
end
