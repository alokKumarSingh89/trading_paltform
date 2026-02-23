class DashboardController < ApplicationController
  def index
    @broker_accounts = BrokerAccount.all.order(:created_at)
    @watchlists = Watchlist.includes(watchlist_items: :instrument).all
    @connected_accounts = @broker_accounts.select(&:connected?)
    @strategies = Strategy.order(active: :desc, created_at: :desc)
  end
end
