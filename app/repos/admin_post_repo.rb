# frozen_string_literal: true

module Crisantemo
  module Repos
    # Posts as the admin panel sees them: every post (drafts, scheduled
    # and deleted included), each translation's state, and version history.
    class AdminPostRepo < Crisantemo::DB::Repo
      include Deps["repos.language_repo"]

      # One saved version of a translation.
      Version = Data.define(:id, :translation_id, :language, :post_id, :title, :abstract, :lead,
                            :body, :image_alt, :minor, :created_at, :published_at, :user_id, :user_name)

      # A translation and its history (newest version first).
      #
      # `state` is :draft (never published), :published (readers see the
      # latest version) or :changed (published, with a newer draft).
      Translation = Data.define(:id, :language, :state, :published_version_id, :versions) do
        # @return [Version] the newest version, which the editor shows
        def latest = versions.first

        # @return [Version, nil] the version readers see
        def published = versions.find { _1.id == published_version_id }
      end

      # A post with its translations by language code. `image_data` is
      # Shrine's JSON (see Content::PostImage), nil for posts saved before
      # images were required.
      Detail = Data.define(:id, :slug, :old_slugs, :published_at, :deleted_at, :image_data, :tags,
                           :translations) do
        def deleted? = !deleted_at.nil?

        # The translation the post edit page shows: the default language's,
        # or else the first one (the language the post was written in).
        #
        # @param default [String] the site's default language code
        # @return [String, nil] nil for a post without translations
        def main_language(default) = translations.key?(default) ? default : translations.keys.first
      end

      # A row of the admin post list.
      Row = Data.define(:id, :slug, :title, :published_at, :deleted_at, :states)

      # @return [Array<Row>] newest first; `states` maps language => state;
      #   titled in the default language, or any
      def list
        default = language_repo.default_code
        details = db[:posts].order(Sequel.desc(:published_at), Sequel.desc(:id)).select_map(:id).map { find(_1) }
        details.map { |detail|
          title = (detail.translations[default] || detail.translations.values.first)&.latest&.title
          Row.new(id: detail.id, slug: detail.slug, title:, published_at: detail.published_at,
                  deleted_at: detail.deleted_at, states: detail.translations.transform_values(&:state))
        }
      end

      # @return [Detail, nil]
      def find(id)
        post = db[:posts].where(id:).first
        return unless post

        slugs = db[:slugs].where(post_id: id).all
        Detail.new(
          id:, slug: slugs.find { _1[:current] }&.fetch(:slug),
          old_slugs: slugs.reject { _1[:current] }.map { _1[:slug] },
          published_at: post[:published_at], deleted_at: post[:deleted_at], image_data: post[:image_data],
          tags: db[:post_tags].join(:tags, {id: :tag_id}).where(post_id: id).order(:slug).select_map(:slug),
          translations: translations(id)
        )
      end

      # @return [Version, nil]
      def version(id)
        versions_dataset.where(Sequel[:post_versions][:id] => id).map { to_version(_1) }.first
      end

      private

      def db = posts.dataset.db

      def translations(post_id)
        rows = db[:post_translations].join(:languages, {code: :language_code})
          .where(post_id:).order(Sequel[:languages][:position])
          .select_all(:post_translations).all
        versions = versions_dataset.where(Sequel[:post_translations][:post_id] => post_id)
          .order(Sequel.desc(Sequel[:post_versions][:id])).map { to_version(_1) }.group_by(&:translation_id)

        rows.to_h { |row|
          history = versions.fetch(row[:id], [])
          state = if row[:published_version_id].nil? then :draft
                  elsif history.first&.id == row[:published_version_id] then :published
                  else :changed
                  end
          [row[:language_code], Translation.new(id: row[:id], language: row[:language_code], state:,
                                                published_version_id: row[:published_version_id],
                                                versions: history)]
        }
      end

      def versions_dataset
        db[:post_versions]
          .join(:post_translations, {id: :post_translation_id})
          .left_join(:users, {id: Sequel[:post_versions][:user_id]})
          .select_all(:post_versions)
          .select_append(Sequel[:post_translations][:language_code], Sequel[:post_translations][:post_id],
                         Sequel[:users][:display_name].as(:user_name))
      end

      def to_version(row)
        Version.new(id: row[:id], translation_id: row[:post_translation_id], language: row[:language_code],
                    post_id: row[:post_id], title: row[:title], abstract: row[:abstract], lead: row[:lead],
                    body: row[:body], image_alt: row[:image_alt], minor: row[:minor], created_at: row[:created_at],
                    published_at: row[:published_at], user_id: row[:user_id], user_name: row[:user_name])
      end
    end
  end
end
