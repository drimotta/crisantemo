# auto_register: false
# frozen_string_literal: true

module Crisantemo
  module Views
    # Helpers available to every template and part.
    class Context < Hanami::View::Context
      include Deps["views.layout_data", "clock"]

      # Rack env key caching the layout data for the current request.
      LAYOUT_KEY = "crisantemo.layout"

      # @return [String] the language of the interface, from the URL suffix
      def language
        request.env.fetch(Web::LanguageSuffix::ENV_KEY, Web::LanguageSuffix::DEFAULT)
      end

      # @return [LayoutData::Data] site settings, sidebar and footer content,
      #   computed once per request
      def layout
        request.env[LAYOUT_KEY] ||= layout_data.call(language:, now: clock.call)
      end

      # @return [Repos::SettingsRepo::Site]
      def site = layout.site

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

      # The route path of the current page without its language suffix
      # (Web::LanguageSuffix already removed it), for language switching.
      def current_route_path
        path = request.env["PATH_INFO"].to_s
        path.empty? ? "/" : path
      end

      # @param time [Time] a UTC timestamp
      # @return [String] the date in the site time zone, written out in the
      #   current language
      def long_date(time)
        i18n.localize(local_date(time), format: :long)
      end

      # @param time [Time] a UTC timestamp
      # @return [Date] the calendar date in the site time zone
      def local_date(time)
        site.local_time(time).to_date
      end
    end
  end
end
