# frozen_string_literal: true

class ApplicationController < ActionController::Base
  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  private

  def current_portfolio
    @current_portfolio ||= Portfolio.current
  end
end
