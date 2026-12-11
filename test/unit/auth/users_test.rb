# frozen_string_literal: true

require "test_helper"

# Drives docs/user-stories/v0.1.0/01-admin-access.md (FIRST USER, USER
# MANAGEMENT) below the web layer.
class UsersTest < DBTest
  def users = Hanami.app["auth.users"]
  def sessions = Hanami.app["auth.sessions"]

  def create(**attrs)
    users.create(display_name: "Ada", email: "ada@example.com", password: "a long passphrase", **attrs)
  end

  test "creates a user with a normalized email and a hashed password" do
    result = create(email: "  Ada@Example.COM ")

    assert result.success?
    user = result.value!
    assert_equal "ada@example.com", user.email
    stored = Hanami.app["relations.users"].by_pk(user.id).one
    refute_equal "a long passphrase", stored[:password_hash]
    assert stored[:password_hash].start_with?("$argon2id$")
  end

  test "rejects invalid input with messages" do
    result = users.create(display_name: "", email: "nope", password: "short")

    assert result.failure?
    errors = result.failure
    assert errors.key?(:display_name)
    assert errors.key?(:email)
    assert errors.key?(:password)
  end

  test "rejects a duplicate email regardless of case" do
    create
    result = create(email: "ADA@example.com")

    assert result.failure?
    assert_includes result.failure[:email].join, "taken"
  end

  test "authenticates with the right password only" do
    create

    assert_equal "ada@example.com", users.authenticate("ADA@example.com", "a long passphrase")&.email
    assert_nil users.authenticate("ada@example.com", "wrong passphrase")
    assert_nil users.authenticate("nobody@example.com", "a long passphrase")
  end

  test "resetting a password replaces it and ends the user's sessions" do
    user = create.value!
    token = sessions.start(user.id).token

    assert users.reset_password(email: "ada@example.com", password: "another long one").success?

    assert_nil users.authenticate("ada@example.com", "a long passphrase")
    refute_nil users.authenticate("ada@example.com", "another long one")
    assert_nil sessions.resolve(token)
  end

  test "resetting the password of an unknown email fails" do
    assert users.reset_password(email: "nobody@example.com", password: "another long one").failure?
  end

  test "updates name, email and optionally the password" do
    user = create.value!

    result = users.update(user.id, display_name: "Ada L.", email: "ada@new.example", password: "")
    assert result.success?
    assert_equal ["Ada L.", "ada@new.example"], [result.value!.display_name, result.value!.email]
    refute_nil users.authenticate("ada@new.example", "a long passphrase")
  end

  test "deletes a user, but never the last one" do
    first = create.value!
    second = create(email: "bob@example.com").value!

    assert users.delete(second.id).success?
    result = users.delete(first.id)
    assert result.failure?
    assert_equal :last_user, result.failure
  end
end
