# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_02_23_000006) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "broker_accounts", force: :cascade do |t|
    t.text "access_token_ciphertext"
    t.text "api_key_ciphertext"
    t.text "api_secret_ciphertext"
    t.string "broker_type", null: false
    t.datetime "created_at", null: false
    t.jsonb "extra_credentials", default: {}, null: false
    t.datetime "last_synced_at"
    t.string "name", null: false
    t.text "refresh_token_ciphertext"
    t.string "status", default: "disconnected", null: false
    t.datetime "token_expires_at"
    t.datetime "updated_at", null: false
    t.string "user_id"
    t.index ["broker_type"], name: "index_broker_accounts_on_broker_type"
    t.index ["status"], name: "index_broker_accounts_on_status"
  end

  create_table "instruments", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.jsonb "broker_tokens", default: {}, null: false
    t.datetime "created_at", null: false
    t.string "exchange", null: false
    t.date "expiry_date"
    t.string "instrument_type", default: "equity", null: false
    t.decimal "lot_size", precision: 10, scale: 2
    t.string "name", null: false
    t.string "segment"
    t.string "symbol", null: false
    t.decimal "tick_size", precision: 10, scale: 4
    t.datetime "updated_at", null: false
    t.index ["active"], name: "index_instruments_on_active"
    t.index ["broker_tokens"], name: "index_instruments_on_broker_tokens", using: :gin
    t.index ["exchange"], name: "index_instruments_on_exchange"
    t.index ["instrument_type"], name: "index_instruments_on_instrument_type"
    t.index ["symbol", "exchange"], name: "index_instruments_on_symbol_and_exchange", unique: true
  end

  create_table "strategies", force: :cascade do |t|
    t.boolean "active", default: false, null: false
    t.bigint "broker_account_id"
    t.datetime "created_at", null: false
    t.text "description"
    t.jsonb "entry_conditions", default: {}, null: false
    t.jsonb "exit_conditions", default: {}, null: false
    t.string "name", null: false
    t.string "product_type", default: "intraday", null: false
    t.jsonb "risk_params", default: {}, null: false
    t.string "strategy_type", default: "manual", null: false
    t.datetime "updated_at", null: false
    t.index ["active"], name: "index_strategies_on_active"
    t.index ["broker_account_id"], name: "index_strategies_on_broker_account_id"
    t.index ["name"], name: "index_strategies_on_name"
    t.index ["strategy_type"], name: "index_strategies_on_strategy_type"
  end

  create_table "strategy_legs", force: :cascade do |t|
    t.string "action", default: "buy", null: false
    t.datetime "created_at", null: false
    t.string "expiry_type"
    t.string "index_name"
    t.bigint "instrument_id"
    t.integer "leg_order", default: 0, null: false
    t.string "option_type"
    t.string "order_type", default: "MARKET", null: false
    t.decimal "price", precision: 10, scale: 2
    t.string "product_type", default: "MIS", null: false
    t.integer "quantity", default: 1, null: false
    t.string "segment"
    t.decimal "stop_loss_pct", precision: 5, scale: 2
    t.bigint "strategy_id", null: false
    t.string "strike_criteria"
    t.decimal "take_profit_pct", precision: 5, scale: 2
    t.decimal "trigger_price", precision: 10, scale: 2
    t.datetime "updated_at", null: false
    t.index ["instrument_id"], name: "index_strategy_legs_on_instrument_id"
    t.index ["strategy_id"], name: "index_strategy_legs_on_strategy_id"
  end

  create_table "strategy_trades", force: :cascade do |t|
    t.bigint "broker_account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "entered_at"
    t.jsonb "entry_orders", default: {}, null: false
    t.jsonb "exit_orders", default: {}, null: false
    t.datetime "exited_at"
    t.decimal "pnl", precision: 10, scale: 2
    t.string "status", default: "open", null: false
    t.bigint "strategy_id", null: false
    t.datetime "updated_at", null: false
    t.index ["broker_account_id"], name: "index_strategy_trades_on_broker_account_id"
    t.index ["strategy_id", "status"], name: "index_strategy_trades_on_strategy_id_and_status"
    t.index ["strategy_id"], name: "index_strategy_trades_on_strategy_id"
  end

  create_table "watchlist_items", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "instrument_id", null: false
    t.integer "position", default: 0, null: false
    t.datetime "updated_at", null: false
    t.bigint "watchlist_id", null: false
    t.index ["instrument_id"], name: "index_watchlist_items_on_instrument_id"
    t.index ["position"], name: "index_watchlist_items_on_position"
    t.index ["watchlist_id", "instrument_id"], name: "index_watchlist_items_on_watchlist_id_and_instrument_id", unique: true
    t.index ["watchlist_id"], name: "index_watchlist_items_on_watchlist_id"
  end

  create_table "watchlists", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.integer "position", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_watchlists_on_name"
    t.index ["position"], name: "index_watchlists_on_position"
  end

  add_foreign_key "strategies", "broker_accounts"
  add_foreign_key "strategy_legs", "instruments"
  add_foreign_key "strategy_legs", "strategies"
  add_foreign_key "strategy_trades", "broker_accounts"
  add_foreign_key "strategy_trades", "strategies"
  add_foreign_key "watchlist_items", "instruments"
  add_foreign_key "watchlist_items", "watchlists"
end
