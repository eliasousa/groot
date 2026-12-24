# frozen_string_literal: true

class ApplicationController < ActionController::Base
  # The app has two parts, each with its own menu. It opens in the last one used.
  AREAS = %w[everyday investments].freeze

  # The part a controller belongs to. What serves both shows the menu of the last one used.
  class_attribute :area, default: "investments"

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  before_action :remember_area, if: -> { request.get? && area }
  helper_method :current_area

  private

  def current_area
    area || cookies[:groot_area].presence_in(AREAS) || "investments"
  end

  def remember_area
    cookies.permanent[:groot_area] = { value: area, httponly: true, same_site: :lax }
  end

  def current_portfolio
    @current_portfolio ||= Portfolio.current
  end
end
