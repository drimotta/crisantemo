# frozen_string_literal: true

require "uri"

module Crisantemo
  module Repos
    # Links shown in the sidebar and the footer, configured in the admin panel.
    class LinkRepo < Crisantemo::DB::Repo
      AREAS = %w[sidebar footer].freeze

      # A link ready to render. Exactly one of `page_slug` (an internal page,
      # to be localized by the view) and `url` (external) is set.
      Link = Data.define(:label, :page_slug, :url)

      # An editable link, for the admin panel.
      Editable = Data.define(:page_id, :url, :labels)

      include Deps["repos.page_repo", "repos.language_repo"]

      # @param area [String] "sidebar" or "footer"
      # @param language [String] language code for labels and page titles
      # @return [Array<Link>] in order; links to deleted pages are left out
      def for_area(area, language:)
        rows = links.dataset.where(area:).order(:position).all
        pages = page_repo.summaries(language:, ids: rows.filter_map { _1[:page_id] })
        labels = labels_for(rows.map { _1[:id] })
        default = language_repo.default_code

        rows.filter_map { |row|
          if row[:page_id]
            page = pages[row[:page_id]]
            Link.new(label: page.title, page_slug: page.slug, url: nil) if page
          else
            texts = labels.fetch(row[:id], {})
            # A label in `language`, else the default language's, else any.
            label = texts[language] || texts[default] || texts.values.first || row[:url]
            Link.new(label:, page_slug: nil, url: row[:url])
          end
        }
      end

      # @return [Array<Editable>] an area's links as stored, for editing
      def editable(area)
        rows = links.dataset.where(area:).order(:position).all
        labels = labels_for(rows.map { _1[:id] })
        rows.map { Editable.new(page_id: _1[:page_id], url: _1[:url], labels: labels.fetch(_1[:id], {})) }
      end

      # Replaces all links of an area, keeping the given order.
      #
      # @param area [String] "sidebar" or "footer"
      # @param links [Array<Hash>] each either {page_id:} or {url:, labels: {code => text}}
      # @raise [ArgumentError] when an area or link is invalid (nothing is saved)
      # @return [void]
      def replace(area:, links:)
        raise ArgumentError, "unknown link area: #{area}" unless AREAS.include?(area)

        links.each { validate(_1) }
        db.transaction do
          db[:links].where(area:).delete
          links.each_with_index do |link, position|
            id = db[:links].insert(area:, position:, page_id: link[:page_id], url: link[:page_id] ? nil : link[:url])
            next if link[:page_id]

            link.fetch(:labels, {}).each do |code, label|
              next if label.to_s.strip.empty?

              db[:link_labels].insert(link_id: id, language_code: code, label: label.strip)
            end
          end
        end
      end

      private

      def db = links.dataset.db

      def labels_for(link_ids)
        db[:link_labels].where(link_id: link_ids).all
          .group_by { _1[:link_id] }
          .transform_values { |rows| rows.to_h { [_1[:language_code], _1[:label]] } }
      end

      def validate(link)
        return if link[:page_id]

        uri = URI.parse(link[:url].to_s)
        raise ArgumentError, "a link needs a page or an http(s) URL" unless %w[http https].include?(uri.scheme) && uri.host
      rescue URI::InvalidURIError
        raise ArgumentError, "invalid URL: #{link[:url]}"
      end
    end
  end
end
