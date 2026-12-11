# frozen_string_literal: true

require "dry/monads"
require "tzinfo"
require "uri"

module Crisantemo
  module Content
    # Validates and saves the site settings form.
    #
    # Values that end up in HTML attributes or HTTP headers are checked
    # strictly: the favicon must be an https URL, and image hosts must be
    # plain host names (they go into the Content-Security-Policy).
    class SettingsEditor
      include Dry::Monads[:result]
      include Deps["repos.settings_repo", "repos.page_repo", "repos.language_repo"]

      HOST = /\A[a-z0-9](?:[a-z0-9-]*[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]*[a-z0-9])?)+(?::\d{1,5})?\z/i
      MAX_TEXT = 200

      # @param form [Hash] see Actions::Admin::Settings::Update for keys
      # @return [Success(true), Failure(Hash)]
      def call(form)
        errors = {}
        errors[:time_zone] = ["is not a known time zone"] unless valid_zone?(form[:time_zone])
        unless form[:favicon_url].to_s.empty? || https_url?(form[:favicon_url])
          errors[:favicon_url] = ["must be an https:// URL"]
        end
        bad_hosts = form[:image_hosts].reject { HOST.match?(_1) }
        errors[:image_hosts] = ["are not valid host names: #{bad_hosts.join(", ")}"] unless bad_hosts.empty?
        default = language_repo.default_code
        if form[:title][default].to_s.strip.empty?
          errors[:title] = ["in the default language must be filled"]
        end
        %i[copyright_holder license].each do |key|
          errors[key] = ["must be at most #{MAX_TEXT} characters"] if form[key].to_s.length > MAX_TEXT
        end
        known_pages = page_repo.summaries(language: default).keys
        if form[:error_page_ids].values.any? { !known_pages.include?(_1) }
          errors[:error_pages] = ["must be existing pages"]
        end
        return Failure(errors) unless errors.empty?

        settings_repo.update(
          title: compact(form[:title]), description: compact(form[:description]),
          time_zone: form[:time_zone], favicon_url: form[:favicon_url].to_s.empty? ? nil : form[:favicon_url],
          copyright_holder: form[:copyright_holder].to_s.strip, license: form[:license].to_s.strip,
          image_hosts: form[:image_hosts].map(&:downcase).uniq,
          error_page_ids: form[:error_page_ids].transform_keys(&:to_s),
          sidebar_components: form[:sidebar_components]
        )
        Success(true)
      end

      private

      def compact(translations) = translations.transform_values { _1.to_s.strip }.reject { _2.empty? }

      def valid_zone?(zone)
        TZInfo::Timezone.get(zone.to_s)
        true
      rescue TZInfo::InvalidTimezoneIdentifier
        false
      end

      def https_url?(url)
        uri = URI.parse(url.to_s)
        uri.scheme == "https" && !uri.host.to_s.empty?
      rescue URI::InvalidURIError
        false
      end
    end
  end
end
