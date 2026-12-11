# auto_register: false
# frozen_string_literal: true

module Crisantemo
  # Base for every admin action that needs a signed-in user.
  #
  # - Resolves the session cookie; without a live session, redirects to the
  #   sign-in page.
  # - Rejects any non-GET request whose `_csrf` parameter doesn't match the
  #   session's CSRF token (403), before the action runs.
  # - Marks responses as not cacheable.
  #
  # Exposes `current_user` and `csrf_token` to views.
  class AdminAction < Crisantemo::Action
    include Deps["auth.sessions"]

    # Name of the session cookie, scoped to the admin path.
    SESSION_COOKIE = "crisantemo_session"

    SAFE_METHODS = %w[GET HEAD].freeze

    # Rack env key holding the CSRF token for the current request's forms.
    CSRF_ENV_KEY = "crisantemo.csrf_token"

    # Rack env key set when an admin previews a draft in the public layout,
    # which then tells search engines not to index the page.
    PREVIEW_ENV_KEY = "crisantemo.preview"

    before :authenticate!
    before :verify_csrf!

    private

    # The admin path prefix under the mount path, for cookies and redirects.
    def admin_path(request, path = "")
      "#{request.env["SCRIPT_NAME"]}/admin#{path}"
    end

    def authenticate!(request, response)
      response.headers["Cache-Control"] = "no-store"
      session = sessions.resolve(request.cookies[SESSION_COOKIE])
      response.redirect_to(admin_path(request, "/sign-in")) unless session

      response[:current_session] = session
      response[:current_user] = session.user
      response[:csrf_token] = session.csrf_token
      # Read by Views::Context#csrf_token, so every template and partial
      # gets the session's token.
      request.env[CSRF_ENV_KEY] = session.csrf_token
    end

    def verify_csrf!(request, response)
      return if SAFE_METHODS.include?(request.request_method)

      expected = response[:csrf_token].to_s
      given = request.params[:_csrf].to_s
      halt 403 unless !expected.empty? && ::Rack::Utils.secure_compare(expected, given)
    end

    # @return [Auth::Users::User]
    def current_user(response) = response[:current_user]
  end
end
