class AddBrokerAccountToStrategies < ActiveRecord::Migration[8.1]
  def change
    add_reference :strategies, :broker_account, null: true, foreign_key: true
  end
end
