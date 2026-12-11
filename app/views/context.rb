# auto_register: false
# frozen_string_literal: true

module Crisantemo
  module Views
    # Helpers available to every template and part.
    class Context < Hanami::View::Context
      # @return [String] the language of the interface, from the URL suffix
      def language
        request.env.fetch(Web::LanguageSuffix::ENV_KEY, Web::LanguageSuffix::DEFAULT)
      end

      # @param path [String] a route path, for example "/hello"
      # @param language [String] defaults to the current language
      # @return [String] the public path under the mount path, in that language
      def localized_path(path, language: self.language)
        Web::Paths.localized(path, language:, script_name: request.env["SCRIPT_NAME"].to_s)
      end

      # @return [String] an absolute URL, for canonical and alternate links
      def localized_url(path, language: self.language)
        "#{request.base_url}#{localized_path(path, language:)}"
      end

      # @param time [Time] a UTC timestamp
      # @return [String] the date only, written out in the current language
      def long_date(time)
        i18n.localize(time.to_date, format: :long)
      end
    end
  end
end
