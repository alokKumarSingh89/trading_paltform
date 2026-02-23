class MarketDataChannel < ApplicationCable::Channel
  # Client subscribes with { instrument_id: 123 }
  def subscribed
    instrument_id = params[:instrument_id]

    if instrument_id.present?
      stream_from "market_data_#{instrument_id}"

      # Immediately send the cached quote if available
      cached = MarketData::Fetcher.cached_quote(instrument_id)
      transmit(cached.merge(instrument_id: instrument_id)) if cached
    else
      reject
    end
  end

  def unsubscribed
    stop_all_streams
  end
end
