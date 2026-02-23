class FetchMarketDataJob < ApplicationJob
  queue_as :market_data

  POLL_INTERVAL = 3.seconds

  def perform
    # Only fetch during market hours
    if MarketHours.open?
      instrument_ids = active_watchlist_instrument_ids
      MarketData::Fetcher.fetch_and_broadcast(instrument_ids) if instrument_ids.any?
    end

    # Self-reschedule for continuous polling.
    # Solid Queue's minimum recurring interval is 1 minute,
    # so we implement sub-minute polling with self-rescheduling.
    self.class.set(wait: POLL_INTERVAL).perform_later
  rescue StandardError => e
    Rails.logger.error "[FetchMarketDataJob] Error: #{e.class} — #{e.message}"
    # Reschedule even on error to prevent polling from stopping
    self.class.set(wait: POLL_INTERVAL).perform_later
  end

  # Start the polling loop if it's not already running.
  def self.ensure_running
    # Check if a job is already enqueued in Solid Queue
    return if SolidQueue::Job.where(class_name: "FetchMarketDataJob")
                              .where("scheduled_at > ?", Time.current)
                              .exists?

    perform_later
  end

  private

  def active_watchlist_instrument_ids
    WatchlistItem.joins(:watchlist).distinct.pluck(:instrument_id)
  end
end
