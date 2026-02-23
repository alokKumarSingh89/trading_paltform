class WatchlistItemsController < ApplicationController
  before_action :set_watchlist

  def create
    @item = @watchlist.watchlist_items.build(instrument_id: params[:watchlist_item][:instrument_id])
    if @item.save
      respond_to do |format|
        format.html { redirect_to @watchlist, notice: "Instrument added to watchlist." }
        format.turbo_stream
      end
    else
      redirect_to @watchlist, alert: "Could not add instrument: #{@item.errors.full_messages.join(', ')}"
    end
  end

  def destroy
    @item = @watchlist.watchlist_items.find(params[:id])
    @item.destroy!
    respond_to do |format|
      format.html { redirect_to @watchlist, notice: "Removed from watchlist." }
      format.turbo_stream
    end
  end

  private

  def set_watchlist
    @watchlist = Watchlist.find(params[:watchlist_id])
  end
end
