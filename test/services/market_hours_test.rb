require "test_helper"

class MarketHoursTest < ActiveSupport::TestCase
  IST = ActiveSupport::TimeZone["Asia/Kolkata"]

  test "open? returns true during trading hours on weekday" do
    # 10:30 AM IST on a Monday
    travel_to IST.parse("2026-02-23 10:30:00") do
      assert MarketHours.open?
    end
  end

  test "open? returns false before market open" do
    travel_to IST.parse("2026-02-23 09:00:00") do
      assert_not MarketHours.open?
    end
  end

  test "open? returns false after market close" do
    travel_to IST.parse("2026-02-23 15:45:00") do
      assert_not MarketHours.open?
    end
  end

  test "open? returns false on Saturday" do
    travel_to IST.parse("2026-02-21 11:00:00") do
      assert_not MarketHours.open?
    end
  end

  test "open? returns false on Sunday" do
    travel_to IST.parse("2026-02-22 11:00:00") do
      assert_not MarketHours.open?
    end
  end

  test "open? returns true at exact open time" do
    travel_to IST.parse("2026-02-23 09:15:00") do
      assert MarketHours.open?
    end
  end

  test "open? returns true at close time" do
    travel_to IST.parse("2026-02-23 15:30:00") do
      assert MarketHours.open?
    end
  end
end
