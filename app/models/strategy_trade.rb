class StrategyTrade < ApplicationRecord
  belongs_to :strategy
  belongs_to :broker_account

  scope :open_trades,   -> { where(status: "open") }
  scope :closed_trades, -> { where(status: "closed") }
end
