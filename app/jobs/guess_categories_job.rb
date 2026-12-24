# frozen_string_literal: true

class GuessCategoriesJob < ApplicationJob
  def perform
    Entry.guess_new
  end
end
