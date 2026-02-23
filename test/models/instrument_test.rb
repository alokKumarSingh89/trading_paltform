require "test_helper"

class InstrumentTest < ActiveSupport::TestCase
  test "valid instrument" do
    instrument = Instrument.new(
      symbol: "RELIANCE",
      name: "Reliance Industries Ltd",
      exchange: "NSE",
      instrument_type: "equity"
    )
    assert instrument.valid?
  end

  test "requires symbol" do
    instrument = Instrument.new(name: "Test", exchange: "NSE", instrument_type: "equity")
    assert_not instrument.valid?
  end

  test "requires exchange" do
    instrument = Instrument.new(symbol: "TEST", name: "Test", instrument_type: "equity")
    assert_not instrument.valid?
  end

  test "enforces unique symbol per exchange" do
    Instrument.create!(symbol: "INFY", name: "Infosys", exchange: "NSE", instrument_type: "equity")
    duplicate = Instrument.new(symbol: "INFY", name: "Infosys Dup", exchange: "NSE", instrument_type: "equity")
    assert_not duplicate.valid?
  end

  test "allows same symbol on different exchange" do
    Instrument.create!(symbol: "INFY", name: "Infosys NSE", exchange: "NSE", instrument_type: "equity")
    bse = Instrument.new(symbol: "INFY", name: "Infosys BSE", exchange: "BSE", instrument_type: "equity")
    assert bse.valid?
  end

  test "broker_token returns correct token for broker" do
    instrument = Instrument.new(
      symbol: "RELIANCE",
      name: "Reliance",
      exchange: "NSE",
      instrument_type: "equity",
      broker_tokens: { "zerodha" => "738561", "upstox" => "NSE_EQ|INE002A01018" }
    )
    assert_equal "738561", instrument.broker_token("zerodha")
    assert_equal "NSE_EQ|INE002A01018", instrument.broker_token("upstox")
    assert_nil instrument.broker_token("dhan")
  end

  test "full_symbol combines exchange and symbol" do
    instrument = Instrument.new(symbol: "TCS", exchange: "NSE", name: "TCS", instrument_type: "equity")
    assert_equal "NSE:TCS", instrument.full_symbol
  end
end
