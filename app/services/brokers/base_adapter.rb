module Brokers
  # Abstract base class for all broker adapters.
  # Each concrete adapter must implement all abstract methods below.
  class BaseAdapter
    attr_reader :account

    def initialize(account)
      @account = account
    end

    # -----------------------------------------------------------------------
    # Authentication
    # -----------------------------------------------------------------------

    # Returns true if this broker requires an OAuth browser redirect to connect.
    # Override to false for brokers that use direct token entry (e.g. Dhan).
    def requires_oauth?
      true
    end

    # Returns the URL the user should visit to begin the OAuth / login flow.
    def login_url
      raise NotImplementedError, "#{self.class}#login_url not implemented"
    end

    # Exchange the authorization code/response for an access token.
    # Updates account with access_token, refresh_token, token_expires_at.
    def exchange_token(params)
      raise NotImplementedError, "#{self.class}#exchange_token not implemented"
    end

    # Refresh a stale access token using the stored refresh_token.
    def refresh_token!
      raise NotImplementedError, "#{self.class}#refresh_token! not implemented"
    end

    # -----------------------------------------------------------------------
    # Market Data
    # -----------------------------------------------------------------------

    # Returns live quote hash for a single instrument token.
    # Expected keys: :ltp, :open, :high, :low, :close, :volume, :change_percent
    def quote(instrument_token)
      raise NotImplementedError, "#{self.class}#quote not implemented"
    end

    # Returns multiple quotes keyed by instrument_token.
    def quotes(instrument_tokens)
      raise NotImplementedError, "#{self.class}#quotes not implemented"
    end

    # Returns OHLCV candles as array of hashes.
    # interval: "minute" | "5minute" | "15minute" | "60minute" | "day"
    def ohlcv(instrument_token, interval:, from:, to:)
      raise NotImplementedError, "#{self.class}#ohlcv not implemented"
    end

    # -----------------------------------------------------------------------
    # Trading
    # -----------------------------------------------------------------------

    # Places an order. Returns the broker's order ID string.
    # params hash: symbol, exchange, transaction_type (:buy/:sell),
    #   order_type (:market/:limit/:sl/:sl_m), product (:mis/:cnf/:nrml),
    #   quantity, price, trigger_price
    def place_order(params)
      raise NotImplementedError, "#{self.class}#place_order not implemented"
    end

    # Modifies an existing open order.
    def modify_order(broker_order_id, params)
      raise NotImplementedError, "#{self.class}#modify_order not implemented"
    end

    # Cancels an open order.
    def cancel_order(broker_order_id)
      raise NotImplementedError, "#{self.class}#cancel_order not implemented"
    end

    # -----------------------------------------------------------------------
    # Portfolio
    # -----------------------------------------------------------------------

    # Returns array of position hashes.
    def positions
      raise NotImplementedError, "#{self.class}#positions not implemented"
    end

    # Returns array of holding hashes.
    def holdings
      raise NotImplementedError, "#{self.class}#holdings not implemented"
    end

    # Returns array of order hashes for the day.
    def orders
      raise NotImplementedError, "#{self.class}#orders not implemented"
    end

    # -----------------------------------------------------------------------
    # Instruments
    # -----------------------------------------------------------------------

    # Returns full instrument dump as array of hashes (called nightly).
    def instruments(exchange: nil)
      raise NotImplementedError, "#{self.class}#instruments not implemented"
    end

    # Exchange segment code used by this broker, e.g. "NSE", "NFO"
    def exchange_code(exchange)
      raise NotImplementedError, "#{self.class}#exchange_code not implemented"
    end

    protected

    def connection
      @connection ||= build_connection
    end

    def build_connection
      Faraday.new(url: base_url) do |conn|
        conn.request :json
        conn.response :json
        conn.request :retry, max: 3, interval: 0.5, exceptions: [
          Faraday::TimeoutError,
          Faraday::ConnectionFailed
        ]
        conn.adapter Faraday.default_adapter
      end
    end

    def base_url
      raise NotImplementedError, "#{self.class}#base_url not implemented"
    end

    def handle_response(response)
      case response.status
      when 200..299
        response.body
      when 401, 403
        raise AuthError.new("Unauthorized: #{response.body}", broker_type: account.broker_type, code: response.status)
      when 429
        raise RateLimitError.new("Rate limit exceeded", broker_type: account.broker_type, code: 429)
      else
        raise BrokerError.new("API error #{response.status}: #{response.body}", broker_type: account.broker_type, code: response.status)
      end
    end

    def access_token
      account.access_token
    end

    def api_key
      account.api_key
    end
  end
end
