class CreateWatchlistItems < ActiveRecord::Migration[8.1]
  def change
    create_table :watchlist_items do |t|
      t.references :watchlist, null: false, foreign_key: true
      t.references :instrument, null: false, foreign_key: true
      t.integer :position, null: false, default: 0

      t.timestamps
    end

    add_index :watchlist_items, [ :watchlist_id, :instrument_id ], unique: true
    add_index :watchlist_items, :position
  end
end
