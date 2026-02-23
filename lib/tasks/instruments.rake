namespace :instruments do
  desc "Download and sync instrument data from Zerodha (NSE + BSE equities)"
  task sync: :environment do
    require "csv"
    require "net/http"

    puts "Syncing instruments from Zerodha..."

    exchanges = %w[NSE BSE]
    synced = 0
    skipped = 0

    exchanges.each do |exchange|
      puts "  Fetching #{exchange} instruments..."
      uri = URI("https://api.kite.trade/instruments/#{exchange}")
      response = Net::HTTP.get_response(uri)

      unless response.is_a?(Net::HTTPSuccess)
        puts "  ERROR: HTTP #{response.code} for #{exchange}"
        next
      end

      rows = CSV.parse(response.body, headers: true)
      puts "  Downloaded #{rows.size} rows"

      rows.each do |row|
        next if row["tradingsymbol"].blank?
        next unless row["instrument_type"].in?(%w[EQ])

        instrument_type = map_instrument_type(row["instrument_type"])

        attrs = {
          name:            row["name"].presence || row["tradingsymbol"],
          exchange:        exchange,
          instrument_type: instrument_type,
          segment:         row["segment"],
          lot_size:        row["lot_size"]&.to_f,
          tick_size:       row["tick_size"]&.to_f,
          expiry_date:     row["expiry"].presence,
          active:          true
        }

        instrument = Instrument.find_or_initialize_by(
          symbol: row["tradingsymbol"],
          exchange: exchange
        )

        # Update broker tokens
        instrument.broker_tokens = instrument.broker_tokens.merge(
          "zerodha" => row["instrument_token"]
        )

        if instrument.update(attrs)
          synced += 1
        else
          skipped += 1
          puts "  SKIP #{row['tradingsymbol']}: #{instrument.errors.full_messages.join(', ')}"
        end
      end

      puts "  Done #{exchange}: #{synced} synced, #{skipped} skipped"
    end

    puts "\nTotal: #{synced} instruments synced."
  end

  desc "Download F&O instruments (NFO)"
  task sync_fno: :environment do
    require "csv"
    require "net/http"

    puts "Syncing NFO instruments from Zerodha..."

    uri = URI("https://api.kite.trade/instruments/NFO")
    response = Net::HTTP.get_response(uri)

    unless response.is_a?(Net::HTTPSuccess)
      puts "ERROR: HTTP #{response.code}"
      exit 1
    end

    rows = CSV.parse(response.body, headers: true)
    puts "Downloaded #{rows.size} rows"

    synced = 0

    rows.each do |row|
      next if row["tradingsymbol"].blank?

      instrument_type = map_instrument_type(row["instrument_type"])

      attrs = {
        name:            row["name"].presence || row["tradingsymbol"],
        exchange:        "NFO",
        instrument_type: instrument_type,
        segment:         row["segment"],
        lot_size:        row["lot_size"]&.to_f,
        tick_size:       row["tick_size"]&.to_f,
        expiry_date:     row["expiry"].presence,
        active:          true
      }

      instrument = Instrument.find_or_initialize_by(
        symbol: row["tradingsymbol"],
        exchange: "NFO"
      )

      instrument.broker_tokens = instrument.broker_tokens.merge(
        "zerodha" => row["instrument_token"]
      )
      instrument.update(attrs)
      synced += 1
    end

    puts "Done: #{synced} NFO instruments synced."
  end

  private

  def map_instrument_type(kite_type)
    {
      "EQ"  => "equity",
      "FUT" => "futures",
      "CE"  => "options",
      "PE"  => "options",
      "ETF" => "equity",
      "IDX" => "index"
    }.fetch(kite_type.to_s.upcase, "equity")
  end
end
