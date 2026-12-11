# frozen_string_literal: true

require "test_helper"
require "stringio"

# Drives docs/user-stories/v0.1.0/01-admin-access.md (FIRST USER).
class ConsoleTest < DBTest
  def console(input)
    @output = StringIO.new
    Crisantemo::Auth::Console.new(input: StringIO.new(input), output: @output)
  end

  test "creates a user, prompting for the password twice" do
    ok = console("a long passphrase\na long passphrase\n").create_user(name: "Ada", email: "ada@example.com")

    assert ok
    refute_nil Hanami.app["auth.users"].authenticate("ada@example.com", "a long passphrase")
    assert_includes @output.string, "Created"
    refute_includes @output.string, "a long passphrase", "the password is never echoed"
  end

  test "refuses mismatched passwords" do
    ok = console("a long passphrase\nanother one here\n").create_user(name: "Ada", email: "ada@example.com")

    refute ok
    assert_includes @output.string, "do not match"
    assert_equal 0, Hanami.app["auth.users"].count
  end

  test "reports validation errors" do
    ok = console("short\nshort\n").create_user(name: "Ada", email: "bad")

    refute ok
    assert_includes @output.string, "email"
    assert_includes @output.string, "password"
  end

  test "resets a password" do
    Hanami.app["auth.users"].create(display_name: "Ada", email: "ada@example.com", password: "a long passphrase")

    ok = console("brand new passphrase\nbrand new passphrase\n").reset_password(email: "ada@example.com")

    assert ok
    refute_nil Hanami.app["auth.users"].authenticate("ada@example.com", "brand new passphrase")
  end

  test "fails clearly for an unknown email" do
    ok = console("brand new passphrase\nbrand new passphrase\n").reset_password(email: "nobody@example.com")

    refute ok
    assert_includes @output.string, "no account"
  end
end
