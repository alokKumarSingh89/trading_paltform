module Brokers
  class AdapterFactory
    ADAPTER_MAP = {
      "zerodha"   => "Brokers::ZerodhaAdapter",
      "upstox"    => "Brokers::UpstoxAdapter",
      "angel_one" => "Brokers::AngelOneAdapter",
      "fyers"     => "Brokers::FyersAdapter",
      "dhan"      => "Brokers::DhanAdapter"
    }.freeze

    def self.for(account)
      adapter_class_name = ADAPTER_MAP[account.broker_type]
      raise ArgumentError, "Unknown broker type: #{account.broker_type}" unless adapter_class_name

      adapter_class_name.constantize.new(account)
    end
  end
end
