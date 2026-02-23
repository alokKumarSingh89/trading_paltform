module Brokers
  # Zerodha Kite Connect API v3 adapter.
  # Docs: https://kite.trade/docs/connect/v3/
  class ZerodhaAdapter < BaseAdapter
    BASE_URL   = "https://api.kite.trade"
    LOGIN_URL  = "https://kite.zerodha.com/connect/login"
    TOKEN_URL  = "#{BASE_URL}/session/token"

    # Kite Connect v3 exchange codes
    EXCHANGE_MAP = {
      "NSE" => "NSE",
      "BSE" => "BSE",
      "NFO" => "NFO",
      "BFO" => "BFO",
      "MCX" => "MCX",
      "CDS" => "CDS",
      "BCD" => "BCD"
    }.freeze

    ORDER_TYPE_MAP = {
      "market" => "MARKET",
      "limit"  => "LIMIT",
      "sl"     => "SL",
      "sl_m"   => "SL-M"
    }.freeze

    PRODUCT_MAP = {
      "mis"        => "MIS",
      "cnc"        => "CNC",
      "nrml"       => "NRML",
      "intraday"   => "MIS",
      "positional" => "CNC"
    }.freeze

    VARIETY_MAP = {
      "regular" => "regular",
      "amo"     => "amo",
      "co"      => "co",
      "iceberg" => "iceberg"
    }.freeze

    def requires_oauth?
      true
    end

    # -----------------------------------------------------------------------
    # Authentication
    # -----------------------------------------------------------------------

    # Step 1: redirect user to this URL to begin login flow.
    def login_url
      "#{LOGIN_URL}?v=3&api_key=#{api_key}"
    end

    # Step 2: after login, Zerodha redirects back with `request_token`.
    # Exchange it for an access_token (Kite Connect v3 docs §Authentication).
    def exchange_token(params)
      request_token = params[:request_token] || params["request_token"]
      raise AuthError.new("Missing request_token", broker_type: "zerodha") unless request_token

      checksum = Digest::SHA256.hexdigest("#{api_key}#{request_token}#{account.api_secret}")

      # Token exchange endpoint does NOT require an Authorization header
      response = connection.post("/session/token") do |req|
        req.headers["X-Kite-Version"] = "3"
        req.body = {
          api_key:       api_key,
          request_token: request_token,
          checksum:      checksum
        }
      end

      data = handle_response(response)["data"]
      account.update!(
        access_token:      data["access_token"],
        refresh_token:     data["refresh_token"],
        token_expires_at:  Time.current.end_of_day,
        status:            "connected"
      )
      data
    end

    # Zerodha issues one access_token per trading day; no refresh endpoint exists.
    def refresh_token!
      raise TokenExpiredError.new(
        "Zerodha tokens expire daily — re-login required via Connect.",
        broker_type: "zerodha"
      )
    end

    # -----------------------------------------------------------------------
    # Market Data
    # -----------------------------------------------------------------------

    def quote(instrument_token)
      data = handle_response(authed_get("/quote?i=#{instrument_token}"))
      raw  = data.dig("data", instrument_token.to_s)
      return nil unless raw

      parse_quote(raw)
    end

    def quotes(instrument_tokens)
      tokens_param = instrument_tokens.map { |t| "i=#{t}" }.join("&")
      data = handle_response(authed_get("/quote?#{tokens_param}"))
      (data["data"] || {}).transform_values { |raw| parse_quote(raw) }
    end

    def ohlcv(instrument_token, interval:, from:, to:)
      kite_interval = map_interval(interval)
      from_str = from.strftime("%Y-%m-%d %H:%M:%S")
      to_str   = to.strftime("%Y-%m-%d %H:%M:%S")
      path     = "/instruments/historical/#{instrument_token}/#{kite_interval}?from=#{from_str}&to=#{to_str}"
      data     = handle_response(authed_get(path))

      (data.dig("data", "candles") || []).map do |c|
        { timestamp: c[0], open: c[1], high: c[2], low: c[3], close: c[4], volume: c[5] }
      end
    end

    # -----------------------------------------------------------------------
    # Trading
    # -----------------------------------------------------------------------

    # place_order params (broker-agnostic):
    #   :symbol, :exchange, :transaction_type (:buy/:sell),
    #   :order_type (:market/:limit/:sl/:sl_m), :product (:mis/:cnc/:nrml),
    #   :quantity, :price, :trigger_price, :variety (optional), :tag (optional)
    def place_order(params)
      variety  = VARIETY_MAP.fetch(params[:variety].to_s, "regular")
      response = authed_post("/orders/#{variety}", {
        tradingsymbol:    params[:symbol],
        exchange:         exchange_code(params[:exchange]),
        transaction_type: params[:transaction_type].to_s.upcase,
        order_type:       map_order_type(params[:order_type]),
        product:          map_product(params[:product]),
        quantity:         params[:quantity].to_i,
        price:            params[:price].to_f,
        trigger_price:    params[:trigger_price].to_f,
        validity:         params[:validity] || "DAY",
        tag:              params[:tag] || "tp"
      })
      data = handle_response(response)
      data.dig("data", "order_id")
    end

    def modify_order(broker_order_id, params)
      response = authed_put("/orders/regular/#{broker_order_id}", {
        order_type:    map_order_type(params[:order_type]),
        quantity:      params[:quantity],
        price:         params[:price],
        trigger_price: params[:trigger_price],
        validity:      params[:validity] || "DAY"
      }.compact)
      handle_response(response).dig("data", "order_id")
    end

    def cancel_order(broker_order_id)
      response = authed_delete("/orders/regular/#{broker_order_id}")
      handle_response(response)
    end

    # -----------------------------------------------------------------------
    # Portfolio
    # -----------------------------------------------------------------------

    def positions
      data = handle_response(authed_get("/portfolio/positions"))
      (data.dig("data", "net") || []).map { |p| parse_position(p) }
    end

    def holdings
      data = handle_response(authed_get("/portfolio/holdings"))
      (data["data"] || []).map { |h| parse_holding(h) }
    end

    def orders
      data = handle_response(authed_get("/orders"))
      (data["data"] || []).map { |o| parse_order(o) }
    end

    # -----------------------------------------------------------------------
    # Instruments
    # -----------------------------------------------------------------------

    def instruments(exchange: nil)
      path = exchange ? "/instruments/#{exchange}" : "/instruments"
      response = connection.get(path) do |req|
        req.headers["X-Kite-Version"] = "3"
      end

      # Zerodha returns CSV, not JSON
      CSV.parse(response.body, headers: true).map do |row|
        {
          token:           row["instrument_token"],
          symbol:          row["tradingsymbol"],
          name:            row["name"],
          exchange:        row["exchange"],
          instrument_type: row["instrument_type"]&.downcase,
          lot_size:        row["lot_size"]&.to_i,
          tick_size:       row["tick_size"]&.to_f,
          expiry:          row["expiry"].presence
        }
      end
    end

    def exchange_code(exchange)
      EXCHANGE_MAP.fetch(exchange.to_s.upcase, exchange.to_s.upcase)
    end

    private

    def base_url
      BASE_URL
    end

    def kite_headers
      {
        "X-Kite-Version" => "3",
        "Authorization"  => "token #{api_key}:#{access_token}"
      }
    end

    def authed_get(path)
      connection.get(path) { |req| req.headers.merge!(kite_headers) }
    end

    def authed_post(path, body = {})
      connection.post(path) do |req|
        req.headers.merge!(kite_headers)
        req.body = body
      end
    end

    def authed_put(path, body = {})
      connection.put(path) do |req|
        req.headers.merge!(kite_headers)
        req.body = body
      end
    end

    def authed_delete(path)
      connection.delete(path) { |req| req.headers.merge!(kite_headers) }
    end

    def parse_quote(raw)
      {
        ltp:            raw["last_price"]&.to_f,
        open:           raw.dig("ohlc", "open")&.to_f,
        high:           raw.dig("ohlc", "high")&.to_f,
        low:            raw.dig("ohlc", "low")&.to_f,
        close:          raw.dig("ohlc", "close")&.to_f,
        volume:         raw["volume_traded"]&.to_i,
        change_percent: raw["net_change"]&.to_f
      }
    end

    def parse_position(raw)
      {
        symbol:         raw["tradingsymbol"],
        exchange:       raw["exchange"],
        product:        raw["product"],
        quantity:       raw["quantity"]&.to_i,
        average_price:  raw["average_price"]&.to_f,
        last_price:     raw["last_price"]&.to_f,
        pnl:            raw["pnl"]&.to_f,
        realised_pnl:   raw["realised"]&.to_f,
        unrealised_pnl: raw["unrealised"]&.to_f,
        broker_token:   raw["instrument_token"]&.to_s
      }
    end

    def parse_holding(raw)
      {
        symbol:        raw["tradingsymbol"],
        exchange:      raw["exchange"],
        quantity:      raw["quantity"]&.to_i,
        average_price: raw["average_price"]&.to_f,
        last_price:    raw["last_price"]&.to_f,
        pnl:           raw["pnl"]&.to_f,
        broker_token:  raw["instrument_token"]&.to_s
      }
    end

    def parse_order(raw)
      {
        broker_order_id:  raw["order_id"],
        symbol:           raw["tradingsymbol"],
        exchange:         raw["exchange"],
        transaction_type: raw["transaction_type"]&.downcase,
        order_type:       raw["order_type"]&.downcase,
        product:          raw["product"]&.downcase,
        quantity:         raw["quantity"]&.to_i,
        filled_quantity:  raw["filled_quantity"]&.to_i,
        price:            raw["price"]&.to_f,
        average_price:    raw["average_price"]&.to_f,
        trigger_price:    raw["trigger_price"]&.to_f,
        status:           raw["status"]&.downcase,
        status_message:   raw["status_message"],
        placed_at:        raw["order_timestamp"]
      }
    end

    def map_interval(interval)
      {
        "1m" => "minute",    "minute"   => "minute",
        "5m" => "5minute",   "5minute"  => "5minute",
        "15m" => "15minute", "15minute" => "15minute",
        "60m" => "60minute", "hour"     => "60minute",
        "1d" => "day",       "day"      => "day"
      }.fetch(interval.to_s, "day")
    end

    def map_order_type(order_type)
      ORDER_TYPE_MAP.fetch(order_type.to_s.downcase, "MARKET")
    end

    def map_product(product)
      PRODUCT_MAP.fetch(product.to_s.downcase, "MIS")
    end
  end
end
