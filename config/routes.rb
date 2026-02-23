Rails.application.routes.draw do
  root "dashboard#index"

  resources :broker_accounts do
    member do
      get    :connect
      delete :disconnect
      post   :refresh_token
    end
    collection do
      get ":broker_type/callback", action: :oauth_callback, as: :oauth_callback
    end
  end

  resources :watchlists do
    resources :watchlist_items, only: [ :create, :destroy ]
  end

  resources :instruments, only: [ :index, :show ]

  resources :strategies do
    member { patch :toggle_active }
    resources :strategy_trades, only: [ :create ] do
      member { patch :exit }
    end
  end

  # Health check
  get "up" => "rails/health#show", as: :rails_health_check
end
