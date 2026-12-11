# frozen_string_literal: true

require "securerandom"

module Crisantemo
  module Actions
    module Admin
      module Sessions
        # The sign-in form.
        #
        # There is no session yet, so the form's CSRF token is a random value
        # also set in a short-lived cookie (double submit); Create compares
        # the two.
        class New < Crisantemo::Action
          # Cookie holding the sign-in form's CSRF token.
          CSRF_COOKIE = "crisantemo_signin_csrf"

          # Shared by New and Create: sets a fresh token cookie and exposes it.
          def self.issue_csrf(request, response)
            token = SecureRandom.urlsafe_base64(32)
            response.set_cookie(CSRF_COOKIE, value: token, path: "#{request.env["SCRIPT_NAME"]}/admin",
                                             httponly: true, secure: !Hanami.env?(:development),
                                             same_site: :strict, max_age: 3600)
            response[:csrf_token] = token
            request.env[AdminAction::CSRF_ENV_KEY] = token
          end

          def handle(request, response)
            response.headers["Cache-Control"] = "no-store"
            self.class.issue_csrf(request, response)
            response[:error] = nil
            response[:email] = ""
          end
        end
      end
    end
  end
end
