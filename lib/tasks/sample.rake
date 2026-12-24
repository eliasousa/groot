# frozen_string_literal: true

namespace :sample do
  desc "Fill the everyday area with made-up banks, to try it without real ones"
  task load: :environment do
    abort "Só em desenvolvimento: aqui ficam os seus dados de verdade." if Rails.env.production?
    abort "Já existe um banco conectado. Nada foi mudado." if BankAccess.exists?

    Pluggy::Sample.load
    puts "Bancos de exemplo prontos. Abra o app em Dia a dia, Revisar."
  end
end
