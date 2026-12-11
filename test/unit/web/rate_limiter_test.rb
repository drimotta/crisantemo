# frozen_string_literal: true

require "test_helper"

class RateLimiterTest < Hanami::Minitest::Test
  # A clock the test moves by hand.
  class FakeClock
    attr_accessor :now

    def initialize = @now = Time.utc(2026, 1, 1)
    def call = now
  end

  def setup
    super
    @clock = FakeClock.new
    @limiter = Crisantemo::Web::RateLimiter.new(clock: @clock)
  end

  test "allows up to the limit within the window, then refuses" do
    3.times { assert @limiter.allow?("search", "1.2.3.4", limit: 3, period: 60) }

    refute @limiter.allow?("search", "1.2.3.4", limit: 3, period: 60)
  end

  test "counts keys and buckets separately" do
    3.times { @limiter.allow?("search", "1.2.3.4", limit: 3, period: 60) }

    assert @limiter.allow?("search", "5.6.7.8", limit: 3, period: 60)
    assert @limiter.allow?("login", "1.2.3.4", limit: 3, period: 60)
  end

  test "allows again once the window has passed" do
    3.times { @limiter.allow?("search", "ip", limit: 3, period: 60) }
    @clock.now += 61

    assert @limiter.allow?("search", "ip", limit: 3, period: 60)
  end

  test "reports whether a key is over the limit without counting" do
    2.times { @limiter.allow?("login", "me", limit: 2, period: 60) }

    assert @limiter.exceeded?("login", "me", limit: 2, period: 60)
    refute @limiter.exceeded?("login", "you", limit: 2, period: 60)
  end

  test "can reset a key" do
    2.times { @limiter.allow?("login", "me", limit: 2, period: 60) }
    @limiter.reset("login", "me")

    refute @limiter.exceeded?("login", "me", limit: 2, period: 60)
  end
end
