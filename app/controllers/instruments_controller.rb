class InstrumentsController < ApplicationController
  def index
    @instruments = Instrument.active
    @instruments = @instruments.search(params[:q]) if params[:q].present?
    @instruments = @instruments.by_exchange(params[:exchange]) if params[:exchange].present?
    @instruments = @instruments.order(:symbol).limit(100)
  end

  def show
    @instrument = Instrument.find(params[:id])
    @watchlists = Watchlist.all
  end
end
