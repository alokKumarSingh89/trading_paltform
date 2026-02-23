class CreateStrategyLegs < ActiveRecord::Migration[8.1]
  def change
    create_table :strategy_legs do |t|
      t.references :strategy,   null: false, foreign_key: true
      t.references :instrument, null: false, foreign_key: true
      t.string  :action,        null: false, default: "buy"
      t.string  :product_type,  null: false, default: "MIS"
      t.integer :quantity,      null: false, default: 1
      t.string  :order_type,    null: false, default: "MARKET"
      t.decimal :price,         precision: 10, scale: 2
      t.decimal :trigger_price, precision: 10, scale: 2
      t.integer :leg_order,     null: false, default: 0
      t.timestamps
    end
  end
end
