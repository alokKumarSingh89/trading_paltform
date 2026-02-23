module Brokers
  # Upstox API v2 adapter.
  # Docs: https://upstox.com/developer/api-documentation/
  class UpstoxAdapter < BaseAdapter
    BASE_URL  = "https://api.upstox.com/v2"
    LOGIN_URL = "https://api.upstox.com/v2/login/authorization/dialog"

    EXCHANGE_MAP = {
      "NSE" => "NSE_EQ", "BSE" => "BSE_EQ",
      "NFO" => "NSE_FO", "MCX" => "MCX_FO"
    }.freeze

    def login_url
      "#{LOGIN_URL}?response_type=code&client_id=#{api_key}&redirect_uri=#{redirect_uri}"
    end

    def exchange_token(params)
      raise NotImplementedError, "Upstox adapter — Phase 5"
    end

    def refresh_token!
      raise NotImplementedError, "Upstox adapter — Phase 5"
    end

    def quote(instrument_token)
      raise NotImplementedError, "Upstox adapter — Phase 5"
    end

    def quotes(instrument_tokens)
      raise NotImplementedError, "Upstox adapter — Phase 5"
    end

    def ohlcv(instrument_token, interval:, from:, to:)
      raise NotImplementedError, "Upstox adapter — Phase 5"
    end

    def place_order(params)
      raise NotImplementedError, "Upstox adapter — Phase 5"
    end

    def modify_order(broker_order_id, params)
      raise NotImplementedError, "Upstox adapter — Phase 5"
    end

    def cancel_order(broker_order_id)
      raise NotImplementedError, "Upstox adapter — Phase 5"
    end

    def positions
      raise NotImplementedError, "Upstox adapter — Phase 5"
    end

    def holdings
      raise NotImplementedError, "Upstox adapter — Phase 5"
    end

    def orders
      raise NotImplementedError, "Upstox adapter — Phase 5"
    end

    def instruments(exchange: nil)
      raise NotImplementedError, "Upstox adapter — Phase 5"
    end

    def exchange_code(exchange)
      EXCHANGE_MAP.fetch(exchange.to_s.upcase, exchange.to_s.upcase)
    end

    private

    def base_url
      BASE_URL
    end

    def redirect_uri
      Rails.application.routes.url_helpers.broker_accounts_oauth_callback_url(
        broker_type: "upstox", host: Rails.application.credentials.app_host || "localhost:3000"
      )
    end
  end
end
