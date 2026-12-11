# frozen_string_literal: true

module Crisantemo
  module Repos
    # Static pages as the admin panel sees them, deleted ones included.
    class AdminPageRepo < Crisantemo::DB::Repo
      # One translation's content.
      Translation = Data.define(:language, :title, :lead, :body, :updated_at)

      # A page with its translations by language code.
      Detail = Data.define(:id, :slug, :deleted_at, :translations) do
        def deleted? = !deleted_at.nil?

        # @return [String] the English title, or any title
        def title = (translations["en"] || translations.values.first)&.title.to_s
      end

      # @return [Array<Detail>] by slug
      def all
        db[:pages].select_map(:id).map { find(_1) }.sort_by(&:slug)
      end

      # @return [Detail, nil]
      def find(id)
        page = db[:pages].where(id:).first
        return unless page

        translations = db[:page_translations].where(page_id: id).all.to_h { |row|
          [row[:language_code], Translation.new(language: row[:language_code], title: row[:title],
                                                lead: row[:lead], body: row[:body], updated_at: row[:updated_at])]
        }
        Detail.new(id:, slug: db[:slugs].where(page_id: id, current: true).get(:slug).to_s,
                   deleted_at: page[:deleted_at], translations:)
      end

      private

      def db = pages.dataset.db
    end
  end
end
