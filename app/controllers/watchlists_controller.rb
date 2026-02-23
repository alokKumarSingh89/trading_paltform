class WatchlistsController < ApplicationController
  before_action :set_watchlist, only: [ :show, :edit, :update, :destroy ]

  def index
    @watchlists = Watchlist.includes(watchlist_items: :instrument).all
  end

  def show
    @watchlist_items = @watchlist.watchlist_items.includes(:instrument)
    @instruments = Instrument.active.order(:symbol).limit(50)
  end

  def new
    @watchlist = Watchlist.new
  end

  def create
    @watchlist = Watchlist.new(watchlist_params)
    if @watchlist.save
      redirect_to @watchlist, notice: "Watchlist created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @watchlist.update(watchlist_params)
      redirect_to @watchlist, notice: "Watchlist updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @watchlist.destroy!
    redirect_to watchlists_path, notice: "Watchlist deleted."
  end

  private

  def set_watchlist
    @watchlist = Watchlist.find(params[:id])
  end

  def watchlist_params
    params.require(:watchlist).permit(:name, :position)
  end
end
