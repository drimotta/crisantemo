# frozen_string_literal: true

require "hanami"
require "sequel"

# Store and read every timestamp in UTC. Scheduling compares publication
# dates with the current time, so a local-time default would shift posts
# by the server's offset. Display time zones are applied in views.
Sequel.default_timezone = :utc

module Crisantemo
  class App < Hanami::App
  end
end
