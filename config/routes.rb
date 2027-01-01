Rails.application.routes.draw do
  root "works#index"

  resources :works do
    resource :merge, only: %i[ new create ], module: :works
  end
  resources :creators do
    resource :merge, only: %i[ new create ], module: :creators
  end
  resource :trash, only: :show
  namespace :trash do
    resources :creators, :works, only: %i[ update destroy ]
  end
  resources :names, only: :index

  resource :first_run, only: %i[ show create ]
  resource :session, only: %i[ new create destroy ] do
    resources :transfers, only: %i[ create show update ], param: :token, module: :sessions
  end
  resource :profile, only: %i[ show update ]
  resources :access_tokens, only: %i[ create destroy ]

  resources :users, only: %i[ index destroy ] do
    resource :password_reset, only: :create, module: :users
    resource :role, only: :update, module: :users
  end
  resource :join_code, only: :update
  get "join/:join_code", to: "users#new", as: :join
  post "join/:join_code", to: "users#create"
  resources :password_resets, only: %i[ show update ], param: :token

  get "up" => "rails/health#show", as: :rails_health_check
end
