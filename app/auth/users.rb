# frozen_string_literal: true

require "dry/monads"
require "dry/validation"

module Crisantemo
  module Auth
    # Admin users: creation, authentication, password resets and edits.
    #
    # Every user is an administrator (no roles). Emails are stored trimmed
    # and lowercased, so sign-in ignores case. Methods that change data
    # return Success(value) or Failure(errors), where errors is a hash of
    # field => messages (or a symbol for whole-operation failures).
    class Users
      include Dry::Monads[:result]
      include Deps["auth.password_hasher", "auth.sessions", "clock", "relations.users"]

      # A user as the app sees it; the password hash never leaves this class.
      User = Data.define(:id, :display_name, :email)

      MIN_PASSWORD = 12
      MAX_PASSWORD = 256
      EMAIL = /\A[^@\s]+@[^@\s]+\.[^@\s]+\z/

      # Validates user attributes. `password` is optional only on update.
      class Contract < Dry::Validation::Contract
        option :password_required, default: -> { true }

        params do
          required(:display_name).filled(:string, max_size?: 100)
          required(:email).filled(:string, max_size?: 254)
          optional(:password).maybe(:string)
        end

        rule(:email) { key.failure("is not a valid email address") unless EMAIL.match?(value) }

        rule(:password) do
          if value.to_s.empty?
            key.failure("must be filled") if password_required
          elsif value.length < MIN_PASSWORD
            key.failure("must be at least #{MIN_PASSWORD} characters")
          elsif value.length > MAX_PASSWORD
            key.failure("must be at most #{MAX_PASSWORD} characters")
          end
        end
      end

      # @return [Success(User), Failure(Hash)]
      def create(display_name:, email:, password:)
        attrs = normalize(display_name:, email:, password:)
        validation = Contract.new.call(attrs)
        return Failure(validation.errors.to_h) if validation.failure?
        return Failure(email: ["is already taken"]) if email_taken?(attrs[:email])

        now = clock.call
        id = users.insert(display_name: attrs[:display_name], email: attrs[:email],
                          password_hash: password_hasher.hash(attrs[:password]),
                          created_at: now, updated_at: now)
        Success(find(id))
      end

      # @return [User, nil] the user, when the email and password match.
      #   Takes the same time whether or not the email exists.
      def authenticate(email, password)
        row = users.where(email: email.to_s.strip.downcase).one
        if row.nil?
          password_hasher.verify_dummy(password)
          return nil
        end

        to_user(row) if password_hasher.verify(password, row[:password_hash])
      end

      # Replaces a user's password and ends all their sessions.
      #
      # @return [Success(User), Failure(Hash)]
      def reset_password(email:, password:)
        row = users.where(email: email.to_s.strip.downcase).one
        return Failure(email: ["has no account"]) unless row

        validation = Contract.new.call(display_name: row[:display_name], email: row[:email], password:)
        return Failure(validation.errors.to_h) if validation.failure?

        users.by_pk(row[:id]).update(password_hash: password_hasher.hash(password), updated_at: clock.call)
        sessions.destroy_all(row[:id])
        Success(to_user(row))
      end

      # Updates name and email, and the password when one is given.
      #
      # @return [Success(User), Failure(Hash)]
      def update(id, display_name:, email:, password: nil)
        attrs = normalize(display_name:, email:, password:)
        validation = Contract.new(password_required: false).call(attrs)
        return Failure(validation.errors.to_h) if validation.failure?
        return Failure(email: ["is already taken"]) if email_taken?(attrs[:email], except: id)

        changes = {display_name: attrs[:display_name], email: attrs[:email], updated_at: clock.call}
        changes[:password_hash] = password_hasher.hash(attrs[:password]) unless attrs[:password].to_s.empty?
        users.by_pk(id).update(changes)
        Success(find(id))
      end

      # Deletes a user, unless it is the last one.
      #
      # @return [Success(true), Failure(:last_user), Failure(:not_found)]
      def delete(id)
        return Failure(:not_found) unless find(id)
        return Failure(:last_user) if users.count <= 1

        users.by_pk(id).delete
        Success(true)
      end

      # @return [User, nil]
      def find(id)
        row = users.by_pk(id).one
        to_user(row) if row
      end

      # @return [Array<User>] by name
      def all = users.order(:display_name).to_a.map { to_user(_1) }

      # @return [Integer]
      def count = users.count

      private

      def normalize(display_name:, email:, password:)
        {display_name: display_name.to_s.strip, email: email.to_s.strip.downcase, password: password}
      end

      def email_taken?(email, except: nil)
        dataset = users.where(email:)
        dataset = dataset.exclude(id: except) if except
        dataset.count.positive?
      end

      def to_user(row) = User.new(id: row[:id], display_name: row[:display_name], email: row[:email])
    end
  end
end
