# frozen_string_literal: true

# One rate limiter for the whole app ("rate_limiter"); its counters live
# in memory.
Hanami.app.register_provider(:rate_limiter) do
  start do
    require "crisantemo/web/rate_limiter"

    register "rate_limiter", Crisantemo::Web::RateLimiter.new(clock: target["clock"])
  end
end
