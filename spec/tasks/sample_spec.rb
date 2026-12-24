# frozen_string_literal: true

require "rails_helper"
require "rake"

RSpec.describe "sample:load" do # rubocop:disable RSpec/DescribeClass
  before do
    Rails.application.load_tasks unless Rake::Task.task_defined?("sample:load")
    Rake::Task["sample:load"].reenable
  end

  it "loads it once, and never where the owner's data is" do
    allow(Rails.env).to receive(:production?).and_return(true)
    expect { Rake::Task["sample:load"].invoke }.to raise_error(SystemExit).and output(/Só em desenvolvimento/).to_stderr
    allow(Rails.env).to receive(:production?).and_call_original

    Rake::Task["sample:load"].reenable
    expect { Rake::Task["sample:load"].invoke }.to output(/prontos/).to_stdout
    Rake::Task["sample:load"].reenable
    expect { Rake::Task["sample:load"].invoke }.to raise_error(SystemExit).and output(/Já existe um banco/).to_stderr
  end
end
