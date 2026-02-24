class AddSlTpToStrategyLegs < ActiveRecord::Migration[8.1]
  def change
    add_column :strategy_legs, :stop_loss_pct,   :decimal, precision: 5, scale: 2
    add_column :strategy_legs, :take_profit_pct, :decimal, precision: 5, scale: 2
  end
end
