class BrokerAccountsController < ApplicationController
  before_action :set_broker_account, only: [ :show, :edit, :update, :destroy, :connect, :disconnect, :refresh_token ]

  def index
    @broker_accounts = BrokerAccount.all.order(:created_at)
  end

  def show
  end

  def new
    @broker_account = BrokerAccount.new
  end

  def create
    @broker_account = BrokerAccount.new(broker_account_params)
    if @broker_account.save
      # Dhan: auto-connect if token already pasted in the form
      if !@broker_account.adapter.requires_oauth? && @broker_account.access_token.present?
        @broker_account.adapter.connect! rescue nil
      end
      redirect_to @broker_account, notice: "Broker account created. #{@broker_account.connected? ? 'Connected.' : 'Click Connect to authorize.'}"
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @broker_account.update(broker_account_params)
      # Dhan: re-connect if a new token was pasted
      if !@broker_account.adapter.requires_oauth? && @broker_account.access_token.present?
        @broker_account.adapter.connect! rescue nil
      end
      redirect_to @broker_account, notice: "Broker account updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @broker_account.destroy!
    redirect_to broker_accounts_path, notice: "Broker account removed."
  end

  ALLOWED_BROKER_DOMAINS = %w[
    kite.zerodha.com api.kite.trade
    api.upstox.com login.upstox.com
    smartapi.angelbroking.com
    api.fyers.in myapi.fyers.in
    api.dhan.co
  ].freeze

  def connect
    adapter = @broker_account.adapter

    # Brokers like Dhan use direct token entry — no OAuth redirect needed
    unless adapter.requires_oauth?
      adapter.connect!
      return redirect_to @broker_account, notice: "Connected successfully."
    end

    url = adapter.login_url
    uri = URI.parse(url)

    unless uri.is_a?(URI::HTTPS) && ALLOWED_BROKER_DOMAINS.include?(uri.host)
      raise Brokers::BrokerError, "Untrusted redirect target: #{uri.host}"
    end

    redirect_to url, allow_other_host: true # brakeman:ignore:Redirect
  rescue URI::InvalidURIError, Brokers::BrokerError => e
    redirect_to @broker_account, alert: "Could not initiate connection: #{e.message}"
  end

  def disconnect
    @broker_account.update!(
      access_token: nil,
      refresh_token: nil,
      token_expires_at: nil,
      status: "disconnected"
    )
    redirect_to @broker_account, notice: "Disconnected successfully."
  end

  def refresh_token
    @broker_account.adapter.refresh_token!
    redirect_to @broker_account, notice: "Token refreshed."
  rescue Brokers::BrokerError => e
    redirect_to @broker_account, alert: "Token refresh failed: #{e.message}"
  end

  def oauth_callback
    broker_type = params[:broker_type]
    account = BrokerAccount.find_by!(broker_type: broker_type, status: [ "connecting", "disconnected" ])

    account.adapter.exchange_token(params.to_unsafe_h)
    redirect_to account, notice: "Successfully connected to #{broker_type.humanize}!"
  rescue ActiveRecord::RecordNotFound
    redirect_to broker_accounts_path, alert: "No matching broker account found for #{broker_type}."
  rescue Brokers::BrokerError => e
    redirect_to broker_accounts_path, alert: "OAuth failed: #{e.message}"
  end

  private

  def set_broker_account
    @broker_account = BrokerAccount.find(params[:id])
  end

  def broker_account_params
    params.require(:broker_account).permit(
      :name, :broker_type, :api_key, :api_secret, :access_token,
      extra_credentials: {}
    )
  end
end
