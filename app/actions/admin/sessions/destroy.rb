# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Sessions
        # Signs out: ends the session on the server and clears the cookie.
        class Destroy < Crisantemo::AdminAction
          def handle(request, response)
            sessions.destroy(request.cookies[SESSION_COOKIE].to_s)
            response.delete_cookie(SESSION_COOKIE, path: admin_path(request))
            response.redirect_to(admin_path(request, "/sign-in"))
          end
        end
      end
    end
  end
end
