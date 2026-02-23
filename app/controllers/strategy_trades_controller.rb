class StrategyTradesController < ApplicationController
  before_action :set_strategy

  # POST /strategies/:strategy_id/strategy_trades → Enter strategy
  def create
    unless @strategy.broker_account
      return redirect_to strategy_path(@strategy), alert: "Assign a broker to this strategy before entering."
    end

    if @strategy.strategy_legs.empty?
      return redirect_to strategy_path(@strategy), alert: "Add at least one leg before entering."
    end

    if @strategy.strategy_trades.open_trades.exists?
      return redirect_to strategy_path(@strategy), alert: "An open trade already exists for this strategy."
    end

    trade = @strategy.strategy_trades.build(
      broker_account: @strategy.broker_account,
      status: "open",
      entered_at: Time.current
    )

    # Abstract legs (index-based) cannot be resolved to contracts without live ATM data.
    # Record the entry without placing broker orders — Phase 5 will add live resolution.
    abstract = @strategy.strategy_legs.all?(&:abstract?)

    entry_orders = {}
    unless abstract
      product_for_leg = ->(leg) {
        leg.product_type.present? ? leg.product_type.downcase.to_sym : @strategy.product_type.to_sym
      }
      @strategy.strategy_legs.each do |leg|
        order_id = @strategy.broker_account.adapter.place_order(
          symbol:           leg.instrument.symbol,
          exchange:         leg.instrument.exchange,
          transaction_type: leg.action,
          order_type:       (leg.order_type || "MARKET").downcase.tr("-", "_").to_sym,
          product:          product_for_leg.call(leg),
          quantity:         leg.quantity,
          price:            leg.price || 0,
          trigger_price:    leg.trigger_price || 0
        )
        entry_orders[leg.id.to_s] = order_id
      end
    end

    trade.entry_orders = entry_orders
    trade.save!

    msg = abstract ? "Trade entry recorded. Live order placement available once contracts are resolved." \
                   : "Strategy entered — #{entry_orders.size} order(s) placed."
    redirect_to strategy_path(@strategy), notice: msg
  rescue StandardError => e
    redirect_to strategy_path(@strategy), alert: "Entry failed: #{e.message}"
  end

  # PATCH /strategies/:strategy_id/strategy_trades/:id/exit → Exit strategy
  def exit
    @trade = @strategy.strategy_trades.find(params[:id])

    unless @trade.status == "open"
      return redirect_to strategy_path(@strategy), alert: "This trade is already closed."
    end

    abstract = @strategy.strategy_legs.all?(&:abstract?)

    exit_orders = {}
    unless abstract
      @strategy.strategy_legs.each do |leg|
        reverse_action = leg.action == "buy" ? "sell" : "buy"
        order_id = @strategy.broker_account.adapter.place_order(
          symbol:           leg.instrument.symbol,
          exchange:         leg.instrument.exchange,
          transaction_type: reverse_action,
          order_type:       (leg.order_type || "MARKET").downcase.tr("-", "_").to_sym,
          product:          (leg.product_type.presence || @strategy.product_type).downcase.to_sym,
          quantity:         leg.quantity,
          price:            leg.price || 0,
          trigger_price:    leg.trigger_price || 0
        )
        exit_orders[leg.id.to_s] = order_id
      end
    end

    @trade.update!(status: "closed", exited_at: Time.current, exit_orders: exit_orders)

    msg = abstract ? "Trade exit recorded." : "Strategy exited — #{exit_orders.size} order(s) placed."
    redirect_to strategy_path(@strategy), notice: msg
  rescue StandardError => e
    redirect_to strategy_path(@strategy), alert: "Exit failed: #{e.message}"
  end

  private

  def set_strategy
    @strategy = Strategy.find(params[:strategy_id])
  end
end
