require "test_helper"

class WatchlistTest < ActiveSupport::TestCase
  test "valid watchlist" do
    watchlist = Watchlist.new(name: "Nifty 50")
    assert watchlist.valid?
  end

  test "requires name" do
    watchlist = Watchlist.new
    assert_not watchlist.valid?
    assert_includes watchlist.errors[:name], "can't be blank"
  end

  test "name length limit of 50" do
    watchlist = Watchlist.new(name: "a" * 51)
    assert_not watchlist.valid?
  end
end
