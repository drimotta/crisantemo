# frozen_string_literal: true

require "json"
require "tzinfo"

module Crisantemo
  module Repos
    # Site-wide settings, edited in the admin panel.
    #
    # Each setting is one row of the `settings` table holding a JSON value.
    # Missing rows fall back to DEFAULTS, so a fresh install works without
    # any configuration.
    class SettingsRepo < Crisantemo::DB::Repo
      include Deps["repos.language_repo"]

      # Sidebar components, in their default order.
      SIDEBAR_COMPONENTS = %w[languages links months tags search].freeze

      DEFAULTS = {
        "title" => {"en" => "Crisantemo"},
        "description" => {},
        "time_zone" => "UTC",
        "favicon_url" => nil,
        "copyright_holder" => "",
        "license" => "",
        "image_hosts" => [],
        "error_page_ids" => {},
        "sidebar_components" => SIDEBAR_COMPONENTS.map { {"key" => _1, "visible" => true} }
      }.freeze

      # One sidebar component and whether it is shown.
      SidebarComponent = Data.define(:key, :visible)

      # A read-only snapshot of all settings. `default_language` is the
      # site's default language (chosen on the admin's languages page),
      # which texts fall back to.
      Site = Data.define(:titles, :descriptions, :time_zone, :favicon_url, :copyright_holder,
                         :license, :image_hosts, :error_page_ids, :sidebar_components,
                         :default_language) do
        # @return [String] the site title in `language`, or in the default
        #   language, or any
        def title(language) = translated(titles, language) || "Crisantemo"

        # @return [String] the site description in `language`, or in the
        #   default language, or any
        def description(language) = translated(descriptions, language) || ""

        # @param time [Time] a UTC time
        # @return [Time] the same instant in the site time zone
        def local_time(time) = TZInfo::Timezone.get(time_zone).to_local(time)

        private

        def translated(texts, language)
          [language, default_language].map { texts[_1] }.find { !_1.to_s.empty? } ||
            texts.values.find { !_1.to_s.empty? }
        end
      end

      # @return [Site]
      def site
        values = DEFAULTS.merge(settings.to_a.to_h { [_1[:key], JSON.parse(_1[:value])] })

        Site.new(
          titles: values["title"], descriptions: values["description"],
          time_zone: values["time_zone"], favicon_url: values["favicon_url"],
          copyright_holder: values["copyright_holder"], license: values["license"],
          image_hosts: values["image_hosts"],
          error_page_ids: values["error_page_ids"].to_h { |status, id| [Integer(status), id] },
          sidebar_components: complete_sidebar(values["sidebar_components"]),
          default_language: language_repo.default_code
        )
      end

      # Saves the given settings; others are left unchanged.
      #
      # @param attributes [Hash{Symbol => Object}] keys from DEFAULTS
      # @raise [ArgumentError] on unknown keys or invalid values
      # @return [void]
      def update(**attributes)
        attributes.each do |key, value|
          key = key.to_s
          raise ArgumentError, "unknown setting: #{key}" unless DEFAULTS.key?(key)

          value = validate(key, value)
          dataset = settings.dataset
          if dataset.where(key:).empty?
            dataset.insert(key:, value: JSON.generate(value))
          else
            dataset.where(key:).update(value: JSON.generate(value))
          end
        end
      end

      private

      def validate(key, value)
        case key
        when "time_zone"
          TZInfo::Timezone.get(value)
          value
        when "sidebar_components"
          value.map { |component|
            component = component.transform_keys(&:to_s)
            unless SIDEBAR_COMPONENTS.include?(component["key"])
              raise ArgumentError, "unknown sidebar component: #{component["key"]}"
            end

            {"key" => component["key"], "visible" => component["visible"] == true}
          }
        else
          value
        end
      rescue TZInfo::InvalidTimezoneIdentifier
        raise ArgumentError, "unknown time zone: #{value}"
      end

      # Stored order first, then any component added in a later release.
      def complete_sidebar(stored)
        components = stored.map { SidebarComponent.new(key: _1["key"], visible: _1["visible"]) }
        missing = SIDEBAR_COMPONENTS - components.map(&:key)
        components + missing.map { SidebarComponent.new(key: _1, visible: true) }
      end
    end
  end
end
