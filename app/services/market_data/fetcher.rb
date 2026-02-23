module MarketData
  class Fetcher
    CACHE_TTL = 5.seconds

    # Fetch live quotes for the given instrument IDs from the first connected broker,
    # cache them, and broadcast via ActionCable.
    def self.fetch_and_broadcast(instrument_ids)
      new(instrument_ids).fetch_and_broadcast
    end

    def initialize(instrument_ids)
      @instrument_ids = instrument_ids
    end

    def fetch_and_broadcast
      return if @instrument_ids.empty?

      broker_account = connected_account
      return unless broker_account

      instruments = Instrument.where(id: @instrument_ids).to_a
      return if instruments.empty?

      broker_tokens = instruments.filter_map do |instrument|
        token = instrument.broker_token(broker_account.broker_type)
        [ instrument.id, token ] if token.present?
      end.to_h

      return if broker_tokens.empty?

      quotes = broker_account.adapter.quotes(broker_tokens.values)

      broker_tokens.each do |instrument_id, token|
        quote = quotes[token]
        next unless quote

        Rails.cache.write(quote_cache_key(instrument_id), quote, expires_in: CACHE_TTL)

        ActionCable.server.broadcast(
          "market_data_#{instrument_id}",
          quote.merge(instrument_id: instrument_id)
        )
      end
    rescue Brokers::AuthError => e
      Rails.logger.warn "[MarketData::Fetcher] Auth error for #{broker_account&.broker_type}: #{e.message}"
    rescue Brokers::RateLimitError => e
      Rails.logger.warn "[MarketData::Fetcher] Rate limited: #{e.message}"
    rescue StandardError => e
      Rails.logger.error "[MarketData::Fetcher] Error: #{e.class} — #{e.message}"
    end

    # Fetch historical OHLCV candles for backtesting/charting.
    def self.fetch_historical(instrument, interval:, from:, to:, broker_account: nil)
      broker_account ||= connected_account
      return [] unless broker_account

      token = instrument.broker_token(broker_account.broker_type)
      return [] unless token.present?

      candles = broker_account.adapter.ohlcv(token, interval: interval, from: from, to: to)

      candles.map do |c|
        {
          instrument_id: instrument.id,
          interval:      interval,
          timestamp:     c[:timestamp],
          open:          c[:open],
          high:          c[:high],
          low:           c[:low],
          close:         c[:close],
          volume:        c[:volume]
        }
      end
    rescue StandardError => e
      Rails.logger.error "[MarketData::Fetcher] Historical error: #{e.class} — #{e.message}"
      []
    end

    def self.cached_quote(instrument_id)
      Rails.cache.read(quote_cache_key(instrument_id))
    end

    def self.quote_cache_key(instrument_id)
      "quote:#{instrument_id}"
    end

    private

    def connected_account
      self.class.connected_account
    end

    def self.connected_account
      BrokerAccount.find_by(status: "connected")
    end
  end
end
