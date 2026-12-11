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
        Web::LanguageSuffix.language(request.env)
      end

      # @return [String] the site's default language (no URL suffix)
      def default_language = Web::LanguageSuffix.default_language(request.env)

      # @return [LayoutData::Data] site settings, sidebar and footer content,
      #   computed once per request
      def layout
        request.env[LAYOUT_KEY] ||= layout_data.call(language:, now: clock.call)
      end

      # @return [Repos::SettingsRepo::Site]
      def site = layout.site

      # The CSRF token for admin forms, set by AdminAction (or the sign-in
      # form). Replaces Hanami's helper, which relies on Hanami sessions;
      # this app keeps its own server-side sessions.
      #
      # @return [String, nil]
      def csrf_token = request.env[AdminAction::CSRF_ENV_KEY]

      # @param path [String] a route path, for example "/hello"
      # @param language [String] defaults to the current language
      # @return [String] the public path under the mount path, in that language
      def localized_path(path, language: self.language)
        Web::Paths.localized(path, language:, default: default_language,
                                   script_name: request.env["SCRIPT_NAME"].to_s)
      end

      # Hanami's asset tags ignore SCRIPT_NAME; this keeps assets working
      # when the HTTP server mounts the app under a path.
      #
      # @param name [String] an asset name, e.g. "app.css" or "theme/app.js"
      # @return [String] the asset's URL under the mount path
      def mounted_asset_url(name)
        "#{request.env["SCRIPT_NAME"]}#{assets[name].url}"
      end

      # @param path [String] an upload's path, e.g. Content::PostImage::Image#path
      # @param absolute [Boolean] include the scheme and host (for og:image)
      # @return [String] the upload's URL under the mount path
      def upload_url(path, absolute: false)
        "#{request.base_url if absolute}#{request.env["SCRIPT_NAME"]}#{path}"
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
