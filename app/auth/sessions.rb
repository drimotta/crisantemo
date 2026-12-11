# frozen_string_literal: true

require "digest"
require "securerandom"

module Crisantemo
  module Auth
    # Server-side admin sessions.
    #
    # The browser only holds a random token; the database stores its
    # SHA-256 digest. A session ends after IDLE_TIMEOUT without requests or
    # ABSOLUTE_TIMEOUT after sign-in, whichever comes first, and can be
    # destroyed on the server (sign-out, password reset).
    class Sessions
      include Deps["clock", "relations.sessions", "relations.users"]

      IDLE_TIMEOUT = 30 * 60
      ABSOLUTE_TIMEOUT = 12 * 60 * 60

      # What a new session hands to the browser (`token`) and to forms
      # (`csrf_token`).
      Started = Data.define(:token, :csrf_token)

      # A live session, with its user.
      Current = Data.define(:id, :user_id, :user, :csrf_token)

      # @param user_id [Integer]
      # @return [Started]
      def start(user_id)
        token = SecureRandom.urlsafe_base64(32)
        csrf_token = SecureRandom.urlsafe_base64(32)
        now = clock.call
        delete_expired(now)
        sessions.insert(user_id:, token_digest: digest(token), csrf_token:, created_at: now, last_seen_at: now)
        Started.new(token:, csrf_token:)
      end

      # Finds the live session for a token and records the activity.
      # Expired sessions are deleted.
      #
      # @return [Current, nil]
      def resolve(token)
        return if token.to_s.empty?

        row = sessions.where(token_digest: digest(token)).one
        return unless row

        now = clock.call
        if now - row[:last_seen_at] > IDLE_TIMEOUT || now - row[:created_at] > ABSOLUTE_TIMEOUT
          sessions.by_pk(row[:id]).delete
          return
        end

        sessions.by_pk(row[:id]).update(last_seen_at: now)
        user = users.by_pk(row[:user_id]).one
        Current.new(id: row[:id], user_id: row[:user_id], csrf_token: row[:csrf_token],
                    user: Users::User.new(id: user[:id], display_name: user[:display_name], email: user[:email]))
      end

      # Ends the session of a token (sign-out).
      def destroy(token)
        sessions.where(token_digest: digest(token.to_s)).delete
      end

      # Ends every session of a user (password reset).
      def destroy_all(user_id)
        sessions.where(user_id:).delete
      end

      private

      def digest(token) = Digest::SHA256.hexdigest(token)

      # Housekeeping on each sign-in, so abandoned sessions don't pile up.
      def delete_expired(now)
        sessions.where { (last_seen_at < now - IDLE_TIMEOUT) | (created_at < now - ABSOLUTE_TIMEOUT) }.delete
      end
    end
  end
end
