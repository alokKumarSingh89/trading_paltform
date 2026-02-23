module Brokers
  # Fyers API v2 adapter.
  # Docs: https://myapi.fyers.in/docs
  class FyersAdapter < BaseAdapter
    BASE_URL  = "https://api.fyers.in/api/v2"
    LOGIN_URL = "https://api.fyers.in/api/v2/generate-authcode"

    def login_url
      "#{LOGIN_URL}?client_id=#{api_key}&redirect_uri=#{redirect_uri}&response_type=code&state=tp"
    end

    def exchange_token(params)
      raise NotImplementedError, "Fyers adapter — Phase 5"
    end

    def refresh_token!
      raise NotImplementedError, "Fyers adapter — Phase 5"
    end

    def quote(instrument_token)
      raise NotImplementedError, "Fyers adapter — Phase 5"
    end

    def quotes(instrument_tokens)
      raise NotImplementedError, "Fyers adapter — Phase 5"
    end

    def ohlcv(instrument_token, interval:, from:, to:)
      raise NotImplementedError, "Fyers adapter — Phase 5"
    end

    def place_order(params)
      raise NotImplementedError, "Fyers adapter — Phase 5"
    end

    def modify_order(broker_order_id, params)
      raise NotImplementedError, "Fyers adapter — Phase 5"
    end

    def cancel_order(broker_order_id)
      raise NotImplementedError, "Fyers adapter — Phase 5"
    end

    def positions
      raise NotImplementedError, "Fyers adapter — Phase 5"
    end

    def holdings
      raise NotImplementedError, "Fyers adapter — Phase 5"
    end

    def orders
      raise NotImplementedError, "Fyers adapter — Phase 5"
    end

    def instruments(exchange: nil)
      raise NotImplementedError, "Fyers adapter — Phase 5"
    end

    def exchange_code(exchange)
      exchange.to_s.upcase
    end

    private

    def base_url
      BASE_URL
    end

    def redirect_uri
      Rails.application.routes.url_helpers.broker_accounts_oauth_callback_url(
        broker_type: "fyers", host: Rails.application.credentials.app_host || "localhost:3000"
      )
    end
  end
end
