module Brokers
  # Angel One SmartAPI adapter.
  # Docs: https://smartapi.angelbroking.com/docs
  class AngelOneAdapter < BaseAdapter
    BASE_URL = "https://apiconnect.angelbroking.com"

    def login_url
      "/broker_accounts/angel_one/connect"
    end

    def exchange_token(params)
      raise NotImplementedError, "Angel One adapter — Phase 5"
    end

    def refresh_token!
      raise NotImplementedError, "Angel One adapter — Phase 5"
    end

    def quote(instrument_token)
      raise NotImplementedError, "Angel One adapter — Phase 5"
    end

    def quotes(instrument_tokens)
      raise NotImplementedError, "Angel One adapter — Phase 5"
    end

    def ohlcv(instrument_token, interval:, from:, to:)
      raise NotImplementedError, "Angel One adapter — Phase 5"
    end

    def place_order(params)
      raise NotImplementedError, "Angel One adapter — Phase 5"
    end

    def modify_order(broker_order_id, params)
      raise NotImplementedError, "Angel One adapter — Phase 5"
    end

    def cancel_order(broker_order_id)
      raise NotImplementedError, "Angel One adapter — Phase 5"
    end

    def positions
      raise NotImplementedError, "Angel One adapter — Phase 5"
    end

    def holdings
      raise NotImplementedError, "Angel One adapter — Phase 5"
    end

    def orders
      raise NotImplementedError, "Angel One adapter — Phase 5"
    end

    def instruments(exchange: nil)
      raise NotImplementedError, "Angel One adapter — Phase 5"
    end

    def exchange_code(exchange)
      exchange.to_s.upcase
    end

    private

    def base_url
      BASE_URL
    end
  end
end
