# frozen_string_literal: true

Rails.application.routes.draw do
  root "areas#show"

  # What a phone reads to install the app
  get "manifest", to: "rails/pwa#manifest", as: :pwa_manifest

  # Investimentos
  resource :portfolio, only: %i[show update]
  resource :prices, only: :update
  resource :goals, only: %i[show update]
  resources :contributions, only: %i[index new create destroy]
  resources :questions, except: :show
  resource :default_questions, only: :create
  resources :holdings, except: %i[index show]

  # Dia a dia
  resource :overview, only: :show
  resource :menu, only: :show
  resource :review, only: :show
  resources :confirmations, only: :create
  resources :transfer_refusals, only: :create
  resource :accuracy, only: :show
  resource :budget, only: %i[show edit update]
  resource :budget_plan, only: %i[edit update]
  resources :entries, except: :show do
    resource :repetition, only: :destroy, controller: "entry_repetitions"
  end
  resources :accounts, except: %i[index show]
  resource :ofx_import, only: %i[new create]
  resource :reconciliation, only: %i[new create update]
  resources :categories, except: %i[show destroy] do
    resource :archive, only: %i[create destroy], controller: "category_archives"
  end
  resources :payables, except: :show do
    resources :settlements, only: %i[create destroy], controller: "payable_settlements"
  end
  resources :bank_accesses, except: :show
  resource :bank_update, only: :create
  resource :organizze_import, only: %i[new create]

  resource :backup, only: %i[show new create]
end
