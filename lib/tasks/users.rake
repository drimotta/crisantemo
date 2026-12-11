# frozen_string_literal: true

# Admin user tasks. Passwords are prompted for, never passed as arguments
# (arguments end up in shell history and process lists).
#
#   bundle exec rake users:create NAME="Ada" EMAIL=ada@example.com
#   bundle exec rake users:reset_password EMAIL=ada@example.com
namespace :users do
  desc "Create an admin user (NAME, EMAIL; the password is prompted for)"
  task :create do
    require "hanami/prepare"
    ok = Crisantemo::Auth::Console.new.create_user(name: ENV.fetch("NAME"), email: ENV.fetch("EMAIL"))
    exit(1) unless ok
  end

  desc "Reset an admin user's password and end their sessions (EMAIL)"
  task :reset_password do
    require "hanami/prepare"
    ok = Crisantemo::Auth::Console.new.reset_password(email: ENV.fetch("EMAIL"))
    exit(1) unless ok
  end
end
