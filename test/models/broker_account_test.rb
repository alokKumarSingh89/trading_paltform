require "test_helper"

class BrokerAccountTest < ActiveSupport::TestCase
  test "valid broker account" do
    account = BrokerAccount.new(
      name: "My Zerodha",
      broker_type: "zerodha",
      status: "disconnected"
    )
    assert account.valid?
  end

  test "requires name" do
    account = BrokerAccount.new(broker_type: "zerodha", status: "disconnected")
    assert_not account.valid?
    assert_includes account.errors[:name], "can't be blank"
  end

  test "raises ArgumentError for invalid broker type" do
    assert_raises(ArgumentError) do
      BrokerAccount.new(name: "Test", broker_type: "unknown_broker", status: "disconnected")
    end
  end

  test "connected? returns false when status is disconnected" do
    account = BrokerAccount.new(
      name: "Test",
      broker_type: "zerodha",
      status: "disconnected"
    )
    assert_not account.connected?
  end

  test "connected? returns false when token is expired" do
    account = BrokerAccount.new(
      name: "Test",
      broker_type: "zerodha",
      status: "connected",
      token_expires_at: 1.hour.ago
    )
    assert_not account.connected?
  end

  test "connected? returns true with valid token" do
    account = BrokerAccount.new(
      name: "Test",
      broker_type: "zerodha",
      status: "connected",
      token_expires_at: 1.hour.from_now
    )
    assert account.connected?
  end

  test "adapter returns zerodha adapter for zerodha account" do
    account = BrokerAccount.new(broker_type: "zerodha", name: "Test", status: "disconnected")
    assert_instance_of Brokers::ZerodhaAdapter, account.adapter
  end

  test "display_name combines name and broker type" do
    account = BrokerAccount.new(name: "My Account", broker_type: "zerodha")
    assert_equal "My Account (Zerodha)", account.display_name
  end
end
