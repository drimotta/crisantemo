# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Sessions
        # Signs in with email and password.
        #
        # - The form's CSRF token must match its cookie (403 otherwise).
        # - Attempts are limited per IP address and per account; past the
        #   limit the request is refused (429) before the password is checked.
        # - Wrong password and unknown email get the same message, in the
        #   same time (Auth::Users#authenticate).
        # - A new session is always started, and any session the browser
        #   presented is ended, so a planted session ID can't be reused.
        class Create < Crisantemo::Action
          include Deps["auth.users", "auth.sessions", "rate_limiter", view: "views.admin.sessions.new"]

          IP_LIMIT = 10
          ACCOUNT_LIMIT = 5
          PERIOD = 15 * 60

          def handle(request, response)
            response.headers["Cache-Control"] = "no-store"
            verify_csrf!(request)

            email = request.params[:email].to_s.strip.downcase
            ip = request.ip.to_s

            if rate_limiter.exceeded?("sign-in-ip", ip, limit: IP_LIMIT, period: PERIOD) ||
               rate_limiter.exceeded?("sign-in-account", email, limit: ACCOUNT_LIMIT, period: PERIOD)
              return fail_with(request, response, 429, "Too many attempts. Try again in a few minutes.", email)
            end

            user = users.authenticate(email, request.params[:password].to_s)
            unless user
              rate_limiter.allow?("sign-in-ip", ip, limit: IP_LIMIT, period: PERIOD)
              rate_limiter.allow?("sign-in-account", email, limit: ACCOUNT_LIMIT, period: PERIOD)
              return fail_with(request, response, 422, "Invalid email or password.", email)
            end

            rate_limiter.reset("sign-in-account", email)
            sessions.destroy(request.cookies[AdminAction::SESSION_COOKIE].to_s)
            started = sessions.start(user.id)
            response.set_cookie(AdminAction::SESSION_COOKIE,
                                value: started.token, path: "#{request.env["SCRIPT_NAME"]}/admin",
                                httponly: true, secure: !Hanami.env?(:development), same_site: :strict)
            response.delete_cookie(New::CSRF_COOKIE, path: "#{request.env["SCRIPT_NAME"]}/admin")
            response.redirect_to("#{request.env["SCRIPT_NAME"]}/admin")
          end

          private

          def verify_csrf!(request)
            expected = request.cookies[New::CSRF_COOKIE].to_s
            given = request.params[:_csrf].to_s
            halt 403 unless !expected.empty? && ::Rack::Utils.secure_compare(expected, given)
          end

          def fail_with(request, response, status, message, email)
            New.issue_csrf(request, response)
            response.status = status
            response.render(view, error: message, email:, csrf_token: response[:csrf_token])
          end
        end
      end
    end
  end
end
