# frozen_string_literal: true

Rails.application.routes.draw do
  root "portfolios#show"

  resource :portfolio, only: :update
  resource :prices, only: :update
  resource :goals, only: %i[show update]
  resources :contributions, only: %i[index new create destroy]
  resources :questions, except: :show
  resource :default_questions, only: :create
  resource :backup, only: %i[show new create]
  resources :holdings, except: %i[index show]
end
