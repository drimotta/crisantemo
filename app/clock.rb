# frozen_string_literal: true

module Crisantemo
  # The current time, in UTC. Registered as "clock".
  #
  # Inject it instead of calling Time.now, so that time-dependent rules
  # (scheduled posts) use one instant per request and can be stubbed.
  class Clock
    # @return [Time] now, in UTC
    def call = Time.now.utc
  end
end
