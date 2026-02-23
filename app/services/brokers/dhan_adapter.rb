module Brokers
  # Dhan HQ API v2 adapter.
  # Docs: https://dhanhq.co/docs/v2/
  #
  # Auth model: Individual traders generate a 24-hour access_token from
  # https://web.dhan.co → My Profile → Access DhanHQ APIs.
  # Paste the token and your Client ID into the broker account form — no OAuth
  # redirect is required.
  class DhanAdapter < BaseAdapter
    BASE_URL = "https://api.dhan.co/v2"

    # Dhan exchange segment codes (Annexure in Dhan docs)
    EXCHANGE_SEGMENT_MAP = {
      "NSE" => "NSE_EQ",
      "BSE" => "BSE_EQ",
      "NFO" => "NSE_FNO",
      "BFO" => "BSE_FNO",
      "CDS" => "NSE_CURRENCY",
      "BCD" => "BSE_CURRENCY",
      "MCX" => "MCX_COMM"
    }.freeze

    # Dhan order types (§Orders — orderType)
    ORDER_TYPE_MAP = {
      "market" => "MARKET",
      "limit"  => "LIMIT",
      "sl"     => "STOP_LOSS",
      "sl_m"   => "STOP_LOSS_MARKET"
    }.freeze

    # Dhan product types (§Orders — productType)
    PRODUCT_TYPE_MAP = {
      "intraday"   => "INTRADAY",
      "mis"        => "INTRADAY",
      "cnc"        => "CNC",
      "nrml"       => "MARGIN",
      "positional" => "CNC",
      "margin"     => "MARGIN"
    }.freeze

    def requires_oauth?
      false
    end

    # -----------------------------------------------------------------------
    # Authentication — Direct Token (no OAuth redirect)
    # -----------------------------------------------------------------------

    # Dhan does not use browser OAuth; return nil so the controller can
    # call connect! directly.
    def login_url
      nil
    end

    # Mark the account as connected once the user has saved their access_token.
    # Called by BrokerAccountsController#connect when requires_oauth? is false.
    def connect!
      raise AuthError.new("Access token is blank — paste it in the account form.", broker_type: "dhan") if access_token.blank?
      raise AuthError.new("Client ID is blank — paste it in the account form.", broker_type: "dhan") if client_id.blank?

      account.update!(
        status:           "connected",
        token_expires_at: 24.hours.from_now
      )
    end

    # Dhan tokens are 24-hour JWTs regenerated manually from the portal.
    def exchange_token(_params)
      raise AuthError.new(
        "Dhan uses direct access tokens. Regenerate at https://web.dhan.co and paste into this account.",
        broker_type: "dhan"
      )
    end

    def refresh_token!
      raise TokenExpiredError.new(
        "Dhan tokens expire every 24 hours. Regenerate at https://web.dhan.co → My Profile → Access DhanHQ APIs.",
        broker_type: "dhan"
      )
    end

    # -----------------------------------------------------------------------
    # Market Data
    # -----------------------------------------------------------------------

    # Dhan quote uses POST /marketfeed/quote (v2)
    def quote(instrument_token)
      # instrument_token expected as "EXCHANGE_SEGMENT:securityId"
      segment, security_id = instrument_token.to_s.split(":")
      segment  ||= "NSE_EQ"
      security_id ||= instrument_token.to_s

      response = authed_post("/marketfeed/quote", {
        dhanClientId: client_id,
        data: { segment => [ security_id.to_i ] }
      })
      data = handle_response(response)
      raw  = data.dig("data", segment, security_id.to_s)
      return nil unless raw

      parse_quote(raw)
    end

    def quotes(_instrument_tokens)
      {}
    end

    def ohlcv(_instrument_token, interval:, from:, to:)
      []
    end

    # -----------------------------------------------------------------------
    # Trading
    # -----------------------------------------------------------------------

    # place_order params (broker-agnostic):
    #   :symbol (securityId for Dhan), :exchange, :transaction_type,
    #   :order_type, :product, :quantity, :price, :trigger_price
    def place_order(params)
      response = authed_post("/orders", {
        dhanClientId:      client_id,
        transactionType:   params[:transaction_type].to_s.upcase,
        exchangeSegment:   exchange_code(params[:exchange]),
        productType:       map_product(params[:product]),
        orderType:         map_order_type(params[:order_type]),
        validity:          "DAY",
        securityId:        params[:symbol].to_s,
        quantity:          params[:quantity].to_i,
        price:             params[:price].to_f,
        triggerPrice:      params[:trigger_price].to_f,
        disclosedQuantity: 0,
        afterMarketOrder:  false
      })
      data = handle_response(response)
      data["orderId"]
    end

    def modify_order(broker_order_id, params)
      response = authed_put("/orders/#{broker_order_id}", {
        dhanClientId:  client_id,
        orderType:     map_order_type(params[:order_type]),
        quantity:      params[:quantity].to_i,
        price:         params[:price].to_f,
        triggerPrice:  params[:trigger_price].to_f,
        validity:      "DAY"
      }.compact)
      handle_response(response)["orderId"]
    end

    def cancel_order(broker_order_id)
      response = authed_delete("/orders/#{broker_order_id}")
      handle_response(response)
    end

    # -----------------------------------------------------------------------
    # Portfolio
    # -----------------------------------------------------------------------

    def positions
      data = handle_response(authed_get("/positions"))
      (data["data"] || []).map { |p| parse_position(p) }
    end

    def holdings
      data = handle_response(authed_get("/holdings"))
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
      raise NotImplementedError, "Dhan instruments endpoint not yet implemented"
    end

    def exchange_code(exchange)
      EXCHANGE_SEGMENT_MAP.fetch(exchange.to_s.upcase, "NSE_EQ")
    end

    private

    def client_id
      account.extra_credentials["client_id"].to_s
    end

    def base_url
      BASE_URL
    end

    def dhan_headers
      {
        "access-token" => access_token.to_s,
        "dhanClientId" => client_id
      }
    end

    def authed_get(path)
      connection.get(path) { |req| req.headers.merge!(dhan_headers) }
    end

    def authed_post(path, body = {})
      connection.post(path) do |req|
        req.headers.merge!(dhan_headers)
        req.body = body
      end
    end

    def authed_put(path, body = {})
      connection.put(path) do |req|
        req.headers.merge!(dhan_headers)
        req.body = body
      end
    end

    def authed_delete(path)
      connection.delete(path) { |req| req.headers.merge!(dhan_headers) }
    end

    def parse_quote(raw)
      {
        ltp:            raw["last_price"]&.to_f,
        open:           raw["open"]&.to_f,
        high:           raw["high"]&.to_f,
        low:            raw["low"]&.to_f,
        close:          raw["close"]&.to_f,
        volume:         raw["volume"]&.to_i,
        change_percent: raw["net_change"]&.to_f
      }
    end

    def parse_position(raw)
      {
        symbol:        raw["tradingSymbol"],
        exchange:      raw["exchangeSegment"],
        product:       raw["productType"],
        quantity:      raw["netQty"]&.to_i,
        average_price: raw["costPrice"]&.to_f,
        last_price:    raw["lastTradedPrice"]&.to_f,
        pnl:           raw["unrealizedProfit"]&.to_f,
        broker_token:  raw["securityId"]&.to_s
      }
    end

    def parse_holding(raw)
      {
        symbol:        raw["tradingSymbol"],
        exchange:      raw["exchangeSegment"],
        quantity:      raw["totalQty"]&.to_i,
        average_price: raw["averageTradingPrice"]&.to_f,
        last_price:    raw["lastTradedPrice"]&.to_f,
        pnl:           raw["totalRealisedProfit"]&.to_f,
        broker_token:  raw["securityId"]&.to_s
      }
    end

    def parse_order(raw)
      {
        broker_order_id:  raw["orderId"],
        symbol:           raw["tradingSymbol"],
        exchange:         raw["exchangeSegment"],
        transaction_type: raw["transactionType"]&.downcase,
        order_type:       raw["orderType"]&.downcase,
        product:          raw["productType"]&.downcase,
        quantity:         raw["quantity"]&.to_i,
        filled_quantity:  raw["filledQty"]&.to_i,
        price:            raw["price"]&.to_f,
        average_price:    raw["averageTradedPrice"]&.to_f,
        trigger_price:    raw["triggerPrice"]&.to_f,
        status:           raw["orderStatus"]&.downcase,
        status_message:   raw["omsErrorDescription"],
        placed_at:        raw["createTime"]
      }
    end

    def map_order_type(order_type)
      ORDER_TYPE_MAP.fetch(order_type.to_s.downcase, "MARKET")
    end

    def map_product(product)
      PRODUCT_TYPE_MAP.fetch(product.to_s.downcase, "INTRADAY")
    end
  end
end
