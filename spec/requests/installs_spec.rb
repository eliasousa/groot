# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Installing on a phone" do
  it "gives the page what the phone needs to open the app in its own window" do
    get portfolio_path
    icon = page.at_css("link[rel=apple-touch-icon]")["href"]
    get page.at_css("link[rel=manifest]")["href"]

    expect(response.media_type).to eq("application/json")
    manifest = response.parsed_body
    expect(manifest).to include("name" => "Groot", "display" => "standalone", "start_url" => "/", "lang" => "pt-BR")
    expect([icon, *manifest["icons"].pluck("src")]).to all(satisfy { Rails.public_path.join(it.delete_prefix("/")).exist? })
  end
end
