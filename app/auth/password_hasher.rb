# frozen_string_literal: true

require "argon2"

module Crisantemo
  module Auth
    # Hashes and verifies admin passwords with argon2id.
    #
    # `verify_dummy` runs the same verification against a fixed hash, so a
    # sign-in with an unknown email takes as long as one with a wrong
    # password and doesn't reveal which emails have accounts.
    class PasswordHasher
      # argon2 defaults (64 MiB, 3 passes) everywhere except tests, where a
      # cheap cost keeps the suite fast. The algorithm is the same.
      COST = if Hanami.env?(:test)
        {t_cost: 1, m_cost: 10, p_cost: 1}.freeze # 1 MiB
      else
        {t_cost: 3, m_cost: 16}.freeze # 64 MiB
      end

      # @param password [String]
      # @return [String] an encoded argon2id hash, salt included
      def hash(password)
        Argon2::Password.new(**COST).create(password)
      end

      # @return [Boolean] true only when `password` matches `digest`
      def verify(password, digest)
        return false if digest.nil? || !digest.start_with?("$argon2")

        Argon2::Password.verify_password(password.to_s, digest)
      rescue Argon2::ArgonHashFail
        false
      end

      # Spends the time of a real verification, for unknown users.
      #
      # @return [false]
      def verify_dummy(password)
        verify(password, dummy_hash)
        false
      end

      private

      def dummy_hash
        @dummy_hash ||= hash("dummy password for timing equalization")
      end
    end
  end
end
