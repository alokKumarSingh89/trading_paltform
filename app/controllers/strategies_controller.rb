class StrategiesController < ApplicationController
  before_action :set_strategy,  only: [ :show, :edit, :update, :destroy, :toggle_active ]
  before_action :load_form_data, only: [ :new, :edit, :create, :update ]

  def index
    @strategies = Strategy.includes(:broker_account, :strategy_legs)
                          .order(active: :desc, created_at: :desc)
  end

  def show
    @strategy = Strategy.includes(strategy_legs: :instrument, strategy_trades: :broker_account)
                        .find(params[:id])
    @open_trade    = @strategy.strategy_trades.open_trades.order(:created_at).last
    @trade_history = @strategy.strategy_trades.closed_trades.order(exited_at: :desc)
  end

  def new
    @strategy = Strategy.new(strategy_type: "manual")
  end

  def create
    @strategy = Strategy.new(strategy_params)
    if @strategy.save
      redirect_to @strategy, notice: "Strategy created successfully."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @strategy.update(strategy_params)
      redirect_to @strategy, notice: "Strategy updated successfully."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @strategy.destroy
    redirect_to strategies_path, notice: "Strategy deleted."
  end

  def toggle_active
    @strategy.update!(active: !@strategy.active)
    redirect_back fallback_location: strategies_path
  end

  private

  def set_strategy
    @strategy = Strategy.find(params[:id])
  end

  def load_form_data
    @broker_accounts = BrokerAccount.order(:name)
  end

  def strategy_params
    params.require(:strategy).permit(
      :name, :strategy_type, :description, :active, :broker_account_id, :product_type,
      risk_params: [ :max_position_size, :max_daily_loss ],
      entry_conditions: [ :start_time, :square_off_time, :tab, :selected_index, :days ],
      strategy_legs_attributes: [
        :id, :instrument_id,
        :index_name, :segment, :option_type, :strike_criteria, :expiry_type,
        :action, :product_type, :quantity, :order_type, :price, :trigger_price,
        :stop_loss_pct, :take_profit_pct,
        :leg_order, :_destroy
      ]
    )
  end
end
