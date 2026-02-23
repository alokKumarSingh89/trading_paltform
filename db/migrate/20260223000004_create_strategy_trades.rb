class CreateStrategyTrades < ActiveRecord::Migration[8.1]
  def change
    create_table :strategy_trades do |t|
      t.references :strategy,       null: false, foreign_key: true
      t.references :broker_account, null: false, foreign_key: true
      t.string   :status,       null: false, default: "open"
      t.datetime :entered_at
      t.datetime :exited_at
      t.decimal  :pnl,          precision: 10, scale: 2
      t.jsonb    :entry_orders, null: false, default: {}
      t.jsonb    :exit_orders,  null: false, default: {}
      t.timestamps
    end

    add_index :strategy_trades, [ :strategy_id, :status ]
  end
end
