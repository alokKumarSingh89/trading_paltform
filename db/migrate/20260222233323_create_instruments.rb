class CreateInstruments < ActiveRecord::Migration[8.1]
  def change
    create_table :instruments do |t|
      t.string :symbol, null: false
      t.string :name, null: false
      t.string :exchange, null: false
      t.string :instrument_type, null: false, default: "equity"
      t.string :segment

      # Per-broker token mapping: { "zerodha" => "738561", "upstox" => "NSE_EQ|..." }
      t.jsonb :broker_tokens, null: false, default: {}

      # Contract details (for F&O)
      t.decimal :lot_size, precision: 10, scale: 2
      t.decimal :tick_size, precision: 10, scale: 4
      t.date :expiry_date

      t.boolean :active, null: false, default: true

      t.timestamps
    end

    add_index :instruments, [ :symbol, :exchange ], unique: true
    add_index :instruments, :exchange
    add_index :instruments, :instrument_type
    add_index :instruments, :broker_tokens, using: :gin
    add_index :instruments, :active
  end
end
