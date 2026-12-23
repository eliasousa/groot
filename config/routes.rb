# frozen_string_literal: true

Rails.application.routes.draw do
  root "portfolios#show"

  resource :portfolio, only: :update
  resource :prices, only: :update
  resources :holdings, except: %i[index show]
end
