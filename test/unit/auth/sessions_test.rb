# frozen_string_literal: true

require "test_helper"

# Drives docs/user-stories/v0.1.0/01-admin-access.md (sessions).
class SessionsTest < DBTest
  # A clock the test moves by hand.
  class FakeClock
    attr_accessor :now

    def initialize = @now = Time.utc(2026, 1, 1, 12)
    def call = now
  end

  def setup
    super
    @clock = FakeClock.new
    @sessions = Crisantemo::Auth::Sessions.new(clock: @clock)
    @user = Hanami.app["auth.users"].create(display_name: "Ada", email: "ada@example.com",
                                           password: "a long passphrase").value!
  end

  test "starts a session with a random token and a CSRF token, storing only a digest" do
    session = @sessions.start(@user.id)

    assert_operator session.token.length, :>=, 40
    assert_operator session.csrf_token.length, :>=, 40
    stored = Hanami.app["relations.sessions"].to_a.first
    refute_equal session.token, stored[:token_digest]
  end

  test "resolves a token to its user and refreshes activity" do
    token = @sessions.start(@user.id).token
    @clock.now += 60

    resolved = @sessions.resolve(token)
    assert_equal @user.id, resolved.user_id
    assert_equal @user.display_name, resolved.user.display_name
  end

  test "expires after the idle timeout" do
    token = @sessions.start(@user.id).token
    @clock.now += Crisantemo::Auth::Sessions::IDLE_TIMEOUT + 1

    assert_nil @sessions.resolve(token)
  end

  test "expires after the absolute timeout even when active" do
    token = @sessions.start(@user.id).token
    step = Crisantemo::Auth::Sessions::IDLE_TIMEOUT - 60
    until @clock.now - Time.utc(2026, 1, 1, 12) > Crisantemo::Auth::Sessions::ABSOLUTE_TIMEOUT
      @clock.now += step
      @sessions.resolve(token)
    end

    assert_nil @sessions.resolve(token)
  end

  test "ends a session on the server" do
    token = @sessions.start(@user.id).token
    @sessions.destroy(token)

    assert_nil @sessions.resolve(token)
  end

  test "starting a session clears out every expired one" do
    @sessions.start(@user.id)
    @clock.now += Crisantemo::Auth::Sessions::IDLE_TIMEOUT + 1

    @sessions.start(@user.id)

    assert_equal 1, Hanami.app["relations.sessions"].count
  end

  test "ignores unknown and blank tokens" do
    assert_nil @sessions.resolve("nope")
    assert_nil @sessions.resolve(nil)
    assert_nil @sessions.resolve("")
  end
end
