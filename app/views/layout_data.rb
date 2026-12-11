# frozen_string_literal: true

module Crisantemo
  module Views
    # Gathers what the public layout shows around every page: site
    # settings, enabled languages, the visible sidebar components in order
    # with their content, and the footer links.
    #
    # Registered as "views.layout_data"; the view context calls it once per
    # request (see Views::Context#layout).
    class LayoutData
      include Deps[
        "repos.settings_repo", "repos.language_repo", "repos.post_repo", "repos.link_repo"
      ]

      # Everything the layout needs, already filtered for the reader.
      #
      # `sidebar` lists the visible components that have something to show,
      # in the configured order, as [key, content] pairs.
      Data = ::Data.define(:site, :languages, :sidebar, :footer_links)

      # @param language [String] the interface language
      # @param now [Time] the current time, in UTC
      # @return [Data]
      def call(language:, now:)
        site = settings_repo.site
        languages = language_repo.all.select(&:enabled)

        sidebar = site.sidebar_components.select(&:visible).filter_map { |component|
          content = sidebar_content(component.key, language:, now:, languages:)
          [component.key, content] unless content.respond_to?(:empty?) && content.empty?
        }

        Data.new(site:, languages:, sidebar:, footer_links: link_repo.for_area("footer", language:))
      end

      private

      def sidebar_content(key, language:, now:, languages:)
        case key
        when "languages" then languages
        when "links" then link_repo.for_area("sidebar", language:)
        when "months" then post_repo.months(language:, now:)
        when "tags" then post_repo.tags_in_use(language:, now:)
        when "search" then :form
        end
      end
    end
  end
end
