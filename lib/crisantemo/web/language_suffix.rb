# frozen_string_literal: true

module Crisantemo
  module Web
    # Rack middleware that reads the language from the last URL segment.
    #
    # `/some-theme/pt-br` reaches the router as `/some-theme`, with "pt-br"
    # stored in `env[ENV_KEY]`. Routes therefore never mention languages, and
    # every public route gets the optional suffix for free.
    #
    # - No suffix: English.
    # - `/en` suffix: 301 to the same URL without it (one canonical URL).
    # - Suffix of a disabled language: 404.
    # - Any other last segment is left alone (language codes are reserved
    #   and can't be slugs, so there is no ambiguity).
    #
    # The admin area is skipped: it is English only.
    class LanguageSuffix
      # Rack env key holding the requested language code.
      ENV_KEY = "crisantemo.language"

      # The default language, which never takes a suffix.
      DEFAULT = "en"

      ADMIN_PREFIX = %r{\A/admin(/|\z)}

      # @param app [#call] the next Rack app
      # @param languages [#call] returns the current list of
      #   {Repos::LanguageRepo::Language}. Called per request so admin changes
      #   apply immediately; defaults to the app's language repo.
      def initialize(app, languages: -> { Hanami.app["repos.language_repo"].all })
        @app = app
        @languages = languages
      end

      # @param env [Hash] the Rack env
      # @return [Array] a Rack response
      def call(env)
        env[ENV_KEY] = DEFAULT
        path = env["PATH_INFO"].to_s
        return @app.call(env) if path.match?(ADMIN_PREFIX)

        head, _, last = path.rpartition("/")
        language = @languages.call.find { _1.code == last }
        return @app.call(env) unless language

        stripped = head.empty? ? "/" : head
        return redirect(env, stripped) if language.code == DEFAULT
        return not_found unless language.enabled

        env[ENV_KEY] = language.code
        env["PATH_INFO"] = stripped
        @app.call(env)
      end

      private

      def redirect(env, path)
        query = env["QUERY_STRING"].to_s
        location = env["SCRIPT_NAME"].to_s + safe_path(path)
        location += "?#{query}" unless query.empty?
        [301, {"location" => location, "content-type" => "text/plain"}, []]
      end

      # Collapses leading slashes and backslashes, so that a crafted path
      # like `//evil.example/en` can't become a protocol-relative URL that
      # sends the reader to another host (open redirect).
      def safe_path(path) = path.sub(%r{\A[/\\]+}, "/")

      def not_found = [404, {"content-type" => "text/plain"}, ["Not Found"]]
    end
  end
end
