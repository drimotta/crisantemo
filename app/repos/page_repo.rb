# frozen_string_literal: true

module Crisantemo
  module Repos
    # Read-side queries for static pages. A page is public unless it is
    # soft-deleted; it has no draft state and no versions.
    class PageRepo < Crisantemo::DB::Repo
      # Language shown when a page has no translation in the requested one.
      FALLBACK_LANGUAGE = "en"

      # A page as shown to readers. `language` is the language of the content
      # shown; `fallback?` is true when that is English instead of the
      # requested language.
      PublicPage = Data.define(:id, :slug, :language, :fallback, :title, :lead, :body, :updated_at) do
        # @return [Boolean]
        def fallback? = fallback
      end

      # A page link target, for sidebar and footer links and the sitemap.
      Summary = Data.define(:id, :slug, :title)

      # @param slug [String] the current slug of the page
      # @param language [String] the requested language code
      # @return [PublicPage, nil]
      def find_public(slug:, language:)
        rows = public_translations(languages: [language, FALLBACK_LANGUAGE].uniq)
          .where(Sequel[:slugs][:slug] => slug)
          .all
        row = rows.find { _1[:language_code] == language } ||
              rows.find { _1[:language_code] == FALLBACK_LANGUAGE }
        return unless row

        PublicPage.new(id: row[:id], slug:, language: row[:language_code],
                       fallback: row[:language_code] != language,
                       title: row[:title], lead: row[:lead], body: row[:body], updated_at: row[:updated_at])
      end

      # Public pages titled in `language` (English when missing), by id.
      #
      # @param ids [Array<Integer>, nil] restrict to these pages
      # @return [Hash{Integer => Summary}]
      def summaries(language:, ids: nil)
        rows = public_translations(languages: [language, FALLBACK_LANGUAGE].uniq)
        rows = rows.where(Sequel[:pages][:id] => ids) if ids
        rows.all
          .group_by { _1[:id] }
          .transform_values { |translations|
            row = translations.find { _1[:language_code] == language } || translations.first
            Summary.new(id: row[:id], slug: row[:slug], title: row[:title])
          }
      end

      private

      def db = pages.dataset.db

      def public_translations(languages:)
        db[:pages]
          .join(:page_translations, {page_id: :id, language_code: languages})
          .join(:slugs, {page_id: Sequel[:pages][:id], current: true})
          .where(Sequel[:pages][:deleted_at] => nil)
          .select(
            Sequel[:pages][:id], Sequel[:slugs][:slug], Sequel[:page_translations][:language_code],
            Sequel[:page_translations][:title], Sequel[:page_translations][:lead],
            Sequel[:page_translations][:body], Sequel[:page_translations][:updated_at]
          )
      end
    end
  end
end
