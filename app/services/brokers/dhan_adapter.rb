module Brokers
  # Dhan API adapter.
  # Docs: https://dhanhq.co/docs/v2/
  class DhanAdapter < BaseAdapter
    BASE_URL = "https://api.dhan.co"

    def login_url
      "/broker_accounts/dhan/connect"
    end

    def exchange_token(params)
      raise NotImplementedError, "Dhan adapter — Phase 5"
    end

    def refresh_token!
      raise NotImplementedError, "Dhan adapter — Phase 5"
    end

    def quote(instrument_token)
      raise NotImplementedError, "Dhan adapter — Phase 5"
    end

    def quotes(instrument_tokens)
      raise NotImplementedError, "Dhan adapter — Phase 5"
    end

    def ohlcv(instrument_token, interval:, from:, to:)
      raise NotImplementedError, "Dhan adapter — Phase 5"
    end

    def place_order(params)
      raise NotImplementedError, "Dhan adapter — Phase 5"
    end

    def modify_order(broker_order_id, params)
      raise NotImplementedError, "Dhan adapter — Phase 5"
    end

    def cancel_order(broker_order_id)
      raise NotImplementedError, "Dhan adapter — Phase 5"
    end

    def positions
      raise NotImplementedError, "Dhan adapter — Phase 5"
    end

    def holdings
      raise NotImplementedError, "Dhan adapter — Phase 5"
    end

    def orders
      raise NotImplementedError, "Dhan adapter — Phase 5"
    end

    def instruments(exchange: nil)
      raise NotImplementedError, "Dhan adapter — Phase 5"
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
