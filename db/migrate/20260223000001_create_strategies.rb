class CreateStrategies < ActiveRecord::Migration[8.1]
  def change
    create_table :strategies do |t|
      t.string  :name,             null: false
      t.string  :strategy_type,    null: false, default: "manual"
      t.text    :description
      t.jsonb   :entry_conditions, null: false, default: {}
      t.jsonb   :exit_conditions,  null: false, default: {}
      t.jsonb   :risk_params,      null: false, default: {}
      t.boolean :active,           null: false, default: false
      t.timestamps
    end

    add_index :strategies, :strategy_type
    add_index :strategies, :active
    add_index :strategies, :name
  end
end
