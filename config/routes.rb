Rails.application.routes.draw do
  resource :session
  resource :registration, only: %i[ new create ]
  resources :items, except: :show do
    post :retire, on: :member
  end
  resources :unworn_items, only: :index
  get "dashboard", to: "dashboard#show"
  resources :outfits, only: %i[ index new create edit update destroy ] do
    post :copy_last, on: :collection
  end

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  root "home#index"
end
