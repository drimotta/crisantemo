# frozen_string_literal: true

require "test_helper"

class PasswordHasherTest < Hanami::Minitest::Test
  def hasher = Crisantemo::Auth::PasswordHasher.new

  test "hashes with argon2id and verifies only the right password" do
    digest = hasher.hash("correct horse battery staple")

    assert digest.start_with?("$argon2id$")
    assert hasher.verify("correct horse battery staple", digest)
    refute hasher.verify("wrong", digest)
  end

  test "never verifies against a missing or malformed hash" do
    refute hasher.verify("x", nil)
    refute hasher.verify("x", "not a hash")
  end

  test "does the same work for unknown users, and always fails" do
    refute hasher.verify_dummy("anything")
  end
end
