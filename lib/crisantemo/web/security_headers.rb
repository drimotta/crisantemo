# frozen_string_literal: true

require "uri"

module Crisantemo
  module Web
    # Rack middleware that adds hardening headers to every response,
    # including error pages and static files.
    #
    # The Content-Security-Policy allows scripts and styles only from this
    # site (no inline code, no eval) and images only from this site plus the
    # image hosts allowed in the settings (and the favicon's host). It
    # replaces Hanami's default policy, which allows inline styles and
    # images from anywhere. Admin pages also allow blob: images: the post
    # editor previews a picked file from a blob: URL (admin/image_picker.js).
    class SecurityHeaders
      STATIC = {
        "strict-transport-security" => "max-age=63072000; includeSubDomains",
        "x-content-type-options" => "nosniff",
        "referrer-policy" => "strict-origin-when-cross-origin",
        "x-frame-options" => "DENY",
        "permissions-policy" => "camera=(), microphone=(), geolocation=(), interest-cohort=()",
        "cross-origin-opener-policy" => "same-origin"
      }.freeze

      # @param app [#call]
      # @param image_hosts [#call] returns the extra hosts allowed in img-src;
      #   defaults to the site settings
      def initialize(app, image_hosts: -> { Web::SecurityHeaders.hosts_from_settings })
        @app = app
        @image_hosts = image_hosts
      end

      def call(env)
        status, headers, body = @app.call(env)
        headers = headers.merge(STATIC)
        headers["content-security-policy"] = policy(admin: admin_path?(env))
        [status, headers, body]
      end

      # Image hosts from the settings, plus the favicon's host.
      #
      # @return [Array<String>]
      def self.hosts_from_settings
        site = Hanami.app["repos.settings_repo"].site
        favicon_host = URI.parse(site.favicon_url.to_s).host if site.favicon_url
        (site.image_hosts + [favicon_host]).compact.uniq
      end

      private

      # @param env [Hash] the Rack env
      # @return [Boolean] whether the request is for the admin area
      def admin_path?(env) = env["PATH_INFO"].to_s.match?(%r{\A/admin(/|\z)})

      # @param admin [Boolean] add blob: images, for the post editor's preview
      def policy(admin: false)
        images = ["'self'", *("blob:" if admin), *safe_hosts.map { "https://#{_1}" }].join(" ")
        [
          "default-src 'none'",
          "script-src 'self'",
          "style-src 'self'",
          "img-src #{images}",
          "font-src 'self'",
          "connect-src 'self'",
          "manifest-src 'self'",
          "form-action 'self'",
          "base-uri 'none'",
          "frame-ancestors 'none'",
          "object-src 'none'"
        ].join("; ")
      end

      # Only plain host names make it into the header, so a bad setting
      # can't inject extra directives. If the settings can't be read (the
      # database is down), only this site's images are allowed.
      def safe_hosts
        @image_hosts.call.select { _1.to_s.match?(/\A[a-z0-9.-]+(:\d+)?\z/i) }
      rescue
        []
      end
    end
  end
end
