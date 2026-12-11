# frozen_string_literal: true

module Crisantemo
  module Web
    # Builds public URLs: the mount path set by the HTTP server, then the
    # route, then the language suffix (none for English).
    #
    # Every link, redirect and canonical URL on the public site must be
    # built here, so that the mount path and language rules stay in one place.
    #
    # @example
    #   Paths.localized("/hello", language: "pt-br", script_name: "/blog")
    #   # => "/blog/hello/pt-br"
    #   Paths.localized("/", language: "pt-br", script_name: "")
    #   # => "/pt-br"
    module Paths
      module_function

      # @param path [String] a route path starting with "/"
      # @param language [String] language code; English adds no suffix
      # @param script_name [String] the mount path, from Rack's SCRIPT_NAME
      # @return [String]
      def localized(path, language:, script_name: "")
        suffixed =
          if language == LanguageSuffix::DEFAULT then path
          elsif path == "/" then "/#{language}"
          else "#{path}/#{language}"
          end
        "#{script_name}#{suffixed}"
      end
    end
  end
end
