class MarketHours
  IST = ActiveSupport::TimeZone["Asia/Kolkata"]
  OPEN_TIME  = { hour: 9,  min: 15 }.freeze
  CLOSE_TIME = { hour: 15, min: 30 }.freeze

  def self.open?
    now = Time.current.in_time_zone(IST)

    return false if now.saturday? || now.sunday?

    open_at  = now.change(**OPEN_TIME)
    close_at = now.change(**CLOSE_TIME)

    now.between?(open_at, close_at)
  end

  def self.next_open
    now = Time.current.in_time_zone(IST)
    candidate = now.change(**OPEN_TIME)
    candidate += 1.day while candidate <= now || candidate.saturday? || candidate.sunday?
    candidate
  end

  def self.seconds_until_open
    [ (next_open - Time.current).ceil, 0 ].max
  end
end
