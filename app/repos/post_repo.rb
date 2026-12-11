# frozen_string_literal: true

module Crisantemo
  module Repos
    # Read-side queries for posts as the public sees them.
    #
    # "Public" always means: not soft-deleted, publication date already
    # passed (a later date means scheduled), and a published version in the
    # requested language. Callers pass `now` explicitly so time-dependent
    # rules are testable and consistent within one request.
    #
    # Queries use the Sequel dataset under the ROM relations, because they
    # join five tables and return flat rows rather than ROM structs.
    class PostRepo < Crisantemo::DB::Repo
      # Posts per page on the index, archives and search results.
      PER_PAGE = 10

      # A tag as shown to readers, named in the current language.
      Tag = Data.define(:slug, :name)

      # One row of a listing. `body` and `abstract` are raw Markdown; build
      # the summary with {Content::Excerpt}.
      Entry = Data.define(:id, :slug, :title, :abstract, :body, :published_at, :tags)

      # One page of a listing.
      Listing = Data.define(:entries, :page, :total_pages) do
        # @return [Boolean] true when the page number is past the last page,
        #   which the public site answers with 404
        def out_of_range? = page > total_pages
      end

      # A post as shown on its own page. `language` is the language of the
      # content actually shown, which differs from the requested one when
      # `fallback?` is true. `edited_at` is nil unless a non-minor version was
      # published after `published_at`.
      PublicPost = Data.define(:id, :slug, :language, :fallback, :title, :lead, :body,
                               :abstract, :published_at, :edited_at, :tags) do
        # @return [Boolean] true when the requested translation was missing
        #   and English is shown instead
        def fallback? = fallback
      end

      # Result of looking up an old slug: the post now lives at `slug`.
      Moved = Data.define(:slug)

      # Language shown when a post has no translation in the requested one.
      FALLBACK_LANGUAGE = "en"

      # Finds a post for its public page.
      #
      # @param slug [String] the slug from the URL, current or old
      # @param language [String] the requested language code
      # @param now [Time] the current time, in UTC
      # @return [PublicPost] when the post is visible at that slug
      # @return [Moved] when `slug` is an old slug of a visible post
      # @return [nil] when there is nothing public to show
      def find_public(slug:, language:, now:)
        slug_row = db[:slugs].where(slug:).exclude(post_id: nil).first
        return unless slug_row

        rows = visible(languages: [language, FALLBACK_LANGUAGE].uniq, now:)
          .where(Sequel[:posts][:id] => slug_row[:post_id])
          .select(
            Sequel[:posts][:id],
            Sequel[:posts][:published_at],
            Sequel[:post_translations][:id].as(:translation_id),
            Sequel[:post_translations][:language_code],
            Sequel[:post_versions][:title],
            Sequel[:post_versions][:abstract],
            Sequel[:post_versions][:lead],
            Sequel[:post_versions][:body]
          )
          .all
        row = rows.find { _1[:language_code] == language } ||
              rows.find { _1[:language_code] == FALLBACK_LANGUAGE }
        return unless row

        unless slug_row[:current]
          return Moved.new(slug: db[:slugs].where(post_id: row[:id], current: true).get(:slug))
        end

        PublicPost.new(
          id: row[:id], slug:, language: row[:language_code],
          fallback: row[:language_code] != language,
          title: row[:title], lead: row[:lead], body: row[:body], abstract: row[:abstract],
          published_at: row[:published_at],
          edited_at: edited_at(row[:translation_id], after: row[:published_at]),
          tags: tags_for([row[:id]], language:).fetch(row[:id], [])
        )
      end

      # @param language [String] language code, for example "pt-br"
      # @param now [Time] the current time, in UTC
      # @param page [Integer] 1-based page number
      # @return [Listing]
      def listing(language:, now:, page:)
        dataset = public_posts(language:, now:)
        total_pages = [(dataset.count.to_f / PER_PAGE).ceil, 1].max

        rows = dataset
          .order(Sequel.desc(Sequel[:posts][:published_at]), Sequel.desc(Sequel[:posts][:id]))
          .limit(PER_PAGE, (page - 1) * PER_PAGE)
          .all

        tags = tags_for(rows.map { _1[:id] }, language:)
        entries = rows.map { |row| Entry.new(**row, tags: tags.fetch(row[:id], [])) }

        Listing.new(entries:, page:, total_pages:)
      end

      private

      def db = posts.dataset.db

      # The one place that defines what readers may see: not deleted, not
      # scheduled, and a published version in one of `languages`.
      # Yields one row per (post, language).
      def visible(languages:, now:)
        db[:posts]
          .join(:post_translations, {post_id: :id, language_code: languages})
          .join(:post_versions, {id: Sequel[:post_translations][:published_version_id]})
          .where(Sequel[:posts][:deleted_at] => nil)
          .where { Sequel[:posts][:published_at] <= now }
      end

      # Posts readers may see in `language` at `now`, one row per post.
      def public_posts(language:, now:)
        visible(languages: language, now:)
          .join(:slugs, {post_id: Sequel[:posts][:id], current: true})
          .select(
            Sequel[:posts][:id],
            Sequel[:slugs][:slug],
            Sequel[:post_versions][:title],
            Sequel[:post_versions][:abstract],
            Sequel[:post_versions][:body],
            Sequel[:posts][:published_at]
          )
      end

      # Publication time of the latest non-minor version published after the
      # post's publication date, for the "edited on" note.
      #
      # Ordering and `get` on the plain column (rather than MAX) keeps
      # Sequel's datetime typecasting, so this returns a Time, not a String.
      def edited_at(translation_id, after:)
        db[:post_versions]
          .where(post_translation_id: translation_id, minor: false)
          .exclude(published_at: nil)
          .where { published_at > after }
          .order(Sequel.desc(:published_at))
          .get(:published_at)
      end

      # Tags of several posts at once (avoids one query per post), named in
      # `language`, or in English when that language has no name.
      #
      # @return [Hash{Integer => Array<Tag>}] post id => tags, sorted by name
      def tags_for(post_ids, language:)
        return {} if post_ids.empty?

        localized = Sequel[:localized]
        english = Sequel[:english]

        db[:post_tags]
          .join(:tags, {id: :tag_id})
          .left_join(Sequel[:tag_names].as(:localized),
                     {tag_id: Sequel[:tags][:id], language_code: language})
          .left_join(Sequel[:tag_names].as(:english),
                     {tag_id: Sequel[:tags][:id], language_code: "en"})
          .where(Sequel[:post_tags][:post_id] => post_ids)
          .select(
            Sequel[:post_tags][:post_id],
            Sequel[:tags][:slug],
            Sequel.function(:coalesce, localized[:name], english[:name], Sequel[:tags][:slug]).as(:name)
          )
          .all
          .group_by { _1[:post_id] }
          .transform_values { |rows| rows.map { Tag.new(slug: _1[:slug], name: _1[:name]) }.sort_by(&:name) }
      end
    end
  end
end
