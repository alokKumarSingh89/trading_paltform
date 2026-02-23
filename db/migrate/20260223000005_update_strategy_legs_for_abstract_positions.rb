class UpdateStrategyLegsForAbstractPositions < ActiveRecord::Migration[8.1]
  def change
    # Make instrument_id nullable so abstract legs (defined by index + strike) are supported
    change_column_null :strategy_legs, :instrument_id, true

    add_column :strategy_legs, :index_name,      :string  # Nifty / BankNifty / etc.
    add_column :strategy_legs, :segment,         :string  # futures / options
    add_column :strategy_legs, :option_type,     :string  # call / put (nil for futures)
    add_column :strategy_legs, :strike_criteria, :string  # ATM / ATM+1 / ATM-1 / etc.
    add_column :strategy_legs, :expiry_type,     :string  # weekly / monthly

    # Strategy-level product type driven by Intraday / Positional toggle
    add_column :strategies, :product_type, :string, default: "intraday", null: false
  end
end
