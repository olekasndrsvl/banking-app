Rails.application.routes.draw do
  root "pages#index"
  get    "/sign_up", to: "users#new"
  post   "/sign_up", to: "users#create"

  resource :session, only: [ :new, :create, :destroy ], path: "sign_in"

  resources :users, only: [ :show, :edit, :update, :destroy ]

  resources :bank_accounts do
    resources :operations, only: [ :index, :new, :create ]
  end

  resources :operations, only: [ :show ]

  resources :bills do
    # Стандартные REST-экшены контроллера уже используются
    # для управления самим ресурсом Bill.
    # Оплата не является редактированием счета,
    # а представляет отдельное доменное действие над существующим счетом,
    # поэтому вынесена в member route.
    member do
      get :payment
      post :pay
    end
  end

  resources :operation_exports, only: [ :index, :create, :show ]
end
