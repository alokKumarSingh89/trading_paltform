class StrategiesController < ApplicationController
  before_action :set_strategy, only: [ :show, :edit, :update, :destroy, :toggle_active ]

  def index
    @strategies = Strategy.order(active: :desc, created_at: :desc)
  end

  def show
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

  def strategy_params
    params.require(:strategy).permit(
      :name, :strategy_type, :description, :active,
      risk_params: [ :quantity, :order_type, :product_type, :max_position_size, :max_daily_loss ]
    )
  end
end
