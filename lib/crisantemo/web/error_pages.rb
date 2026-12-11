# frozen_string_literal: true

require "logger"

module Crisantemo
  module Web
    # Rack middleware that turns 404 and 500 responses, and uncaught
    # exceptions, into the site's error pages.
    #
    # The page is rendered by the app itself: the middleware calls the app
    # again with PATH_INFO set to ERROR_PATH (plus the language suffix) and
    # the status in the env, so error pages get the normal layout, language
    # and the static page chosen in the settings (Actions::Errors::Show).
    #
    # If rendering the error page fails too (for example the database is
    # unavailable), the pre-rendered public/500.html is served. Exception
    # details are logged, never shown.
    class ErrorPages
      # Internal route of the error page action.
      ERROR_PATH = "/__error"

      # Rack env key with the status to render; only this middleware sets it.
      STATUS_KEY = "crisantemo.error_status"

      # Header the error action sets so its own 404/500 isn't replaced again.
      MARKER = "x-crisantemo-error-page"

      HANDLED = [404, 500].freeze

      # @param app [#call] the next Rack app
      # @param fallback_html [String, nil] served when the error page can't
      #   be rendered; defaults to public/500.html
      # @param logger [Logger, nil] defaults to the app's logger
      def initialize(app, fallback_html: nil, logger: nil)
        @app = app
        @fallback_html = fallback_html
        @logger = logger
      end

      def call(env)
        status, headers, body = @app.call(env)

        if headers&.key?(MARKER)
          headers = headers.reject { |key, _| key == MARKER }
          return [status, headers, body]
        end
        return [status, headers, body] unless HANDLED.include?(status.to_i)

        body.close if body.respond_to?(:close)
        render_error(env, status.to_i)
      rescue => error
        # In production Hanami's router raises for unknown URLs instead of
        # answering 404 (it does answer 404 in test and development).
        return render_error(env, 404) if not_found_error?(error)

        logger.error("#{error.class}: #{error.message}\n#{Array(error.backtrace).first(10).join("\n")}")
        render_error(env, 500)
      end

      private

      def not_found_error?(error)
        defined?(Hanami::Router::NotFoundError) && error.is_a?(Hanami::Router::NotFoundError)
      end

      def render_error(original_env, status)
        language = original_env[LanguageSuffix::ENV_KEY]
        env = original_env.merge(
          "PATH_INFO" => (language && language != LanguageSuffix.default_language(original_env)) ? "#{ERROR_PATH}/#{language}" : ERROR_PATH,
          "REQUEST_METHOD" => "GET",
          "QUERY_STRING" => "",
          STATUS_KEY => status
        )
        env.delete(LanguageSuffix::ENV_KEY)

        _, headers, body = @app.call(env)
        [status, headers.reject { |key, _| key == MARKER }, body]
      rescue => error
        logger.error("error page failed: #{error.class}: #{error.message}")
        [500, {"content-type" => "text/html; charset=utf-8"}, [fallback_html]]
      end

      def logger
        @logger ||= Hanami.app["logger"]
      rescue
        @logger = Logger.new($stderr)
      end

      def fallback_html
        @fallback_html ||= begin
          File.read(File.join(Hanami.app.root, "public", "500.html"))
        rescue
          "<!DOCTYPE html><title>Error</title><p>Something went wrong.</p>"
        end
      end
    end
  end
end
