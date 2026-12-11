# frozen_string_literal: true

module Crisantemo
  module Web
    # Builds public URLs: the mount path set by the HTTP server, then the
    # route, then the language suffix (none for the default language).
    #
    # Every link, redirect and canonical URL on the public site must be
    # built here, so that the mount path and language rules stay in one place.
    #
    # @example
    #   Paths.localized("/hello", language: "pt-br", default: "en", script_name: "/blog")
    #   # => "/blog/hello/pt-br"
    #   Paths.localized("/", language: "pt-br", default: "en")
    #   # => "/pt-br"
    #   Paths.localized("/hello", language: "pt-br", default: "pt-br")
    #   # => "/hello"
    module Paths
      module_function

      # @param path [String] a route path starting with "/"
      # @param language [String] language code
      # @param default [String] the default language, which adds no suffix
      #   (LanguageSuffix.default_language)
      # @param script_name [String] the mount path, from Rack's SCRIPT_NAME
      # @return [String]
      def localized(path, language:, default:, script_name: "")
        suffixed =
          if language == default then path
          elsif path == "/" then "/#{language}"
          else "#{path}/#{language}"
          end
        "#{script_name}#{suffixed}"
      end
    end
  end
end
