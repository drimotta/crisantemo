# frozen_string_literal: true

module Crisantemo
  module Web
    # Fixed-window request counter, kept in memory.
    #
    # Used to throttle search (per IP) and sign-in attempts (per IP and per
    # account). A single process is enough for a SQLite-backed blog; with
    # several processes each would count separately, which only loosens the
    # limits proportionally.
    #
    # Registered as "web.rate_limiter" by config/providers/rate_limiter.rb,
    # so the whole app shares one instance.
    class RateLimiter
      # @param clock [#call] returns the current Time
      def initialize(clock:)
        @clock = clock
        @windows = {}
        @mutex = Mutex.new
      end

      # Counts one attempt and says whether it is within the limit.
      #
      # @param bucket [String] what is being limited, e.g. "search"
      # @param key [String] who is being limited, e.g. an IP address
      # @param limit [Integer] attempts allowed per period
      # @param period [Integer] window length in seconds
      # @return [Boolean] false once the limit is exceeded in this window
      def allow?(bucket, key, limit:, period:)
        @mutex.synchronize do
          window = current_window(bucket, key, period)
          window[:count] += 1
          window[:count] <= limit
        end
      end

      # @return [Boolean] whether the limit is already used up, without counting
      def exceeded?(bucket, key, limit:, period:)
        @mutex.synchronize { current_window(bucket, key, period)[:count] >= limit }
      end

      # Forgets the attempts of one key (after a successful sign-in).
      def reset(bucket, key)
        @mutex.synchronize { @windows.delete([bucket, key]) }
      end

      # Forgets everything (for tests).
      def clear
        @mutex.synchronize { @windows.clear }
      end

      private

      def current_window(bucket, key, period)
        now = @clock.call
        window = @windows[[bucket, key]]
        if window.nil? || now - window[:started_at] >= period
          prune(now, period) if @windows.size > 10_000
          window = @windows[[bucket, key]] = {started_at: now, count: 0}
        end
        window
      end

      # Bounds memory when many addresses are seen.
      def prune(now, period)
        @windows.delete_if { |_, window| now - window[:started_at] >= period }
      end
    end
  end
end
