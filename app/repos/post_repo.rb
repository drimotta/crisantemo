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
      include Deps["content.post_image", "repos.language_repo"]

      # Posts per page on the index, archives and search results.
      PER_PAGE = 10

      # A tag as shown to readers, named in the current language.
      Tag = Data.define(:slug, :name)

      # One row of a listing. `body` and `abstract` are raw Markdown; build
      # the summary with {Content::Excerpt}. `image` is a
      # {Content::PostImage::Image}, nil for posts saved before images were
      # required; `image_alt` describes it in the listing's language.
      Entry = Data.define(:id, :slug, :title, :abstract, :body, :published_at, :image, :image_alt, :tags)

      # One page of a listing.
      Listing = Data.define(:entries, :page, :total_pages) do
        # @return [Boolean] true when the page number is past the last page,
        #   which the public site answers with 404
        def out_of_range? = page > total_pages
      end

      # A month that has public posts, for the sidebar's month navigation.
      # `month` is the first day of that month.
      Month = Data.define(:month, :count)

      # A post as shown on its own page. `language` is the language of the
      # content actually shown, which differs from the requested one when
      # `fallback?` is true. `edited_at` is nil unless a non-minor version was
      # published after `published_at`.
      #
      # `languages` lists every language the post is published in, for
      # hreflang alternates. `image` and `image_alt` are as in {Entry}, the
      # alt text in the language shown.
      PublicPost = Data.define(:id, :slug, :language, :fallback, :title, :lead, :body,
                               :abstract, :published_at, :edited_at, :image, :image_alt, :tags,
                               :languages) do
        # @return [Boolean] true when the requested translation was missing
        #   and another one is shown instead (see Content::LanguageFallback)
        def fallback? = fallback
      end

      # Result of looking up an old slug: the post now lives at `slug`.
      Moved = Data.define(:slug)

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

        rows = visible(languages: nil, now:)
          .where(Sequel[:posts][:id] => slug_row[:post_id])
          .select(
            Sequel[:posts][:id],
            Sequel[:posts][:published_at],
            Sequel[:post_translations][:id].as(:translation_id),
            Sequel[:post_translations][:language_code],
            Sequel[:post_versions][:title],
            Sequel[:post_versions][:abstract],
            Sequel[:post_versions][:lead],
            Sequel[:post_versions][:body],
            Sequel[:post_versions][:image_alt],
            Sequel[:posts][:image_data]
          )
          .all
        row = Content::LanguageFallback.pick(rows, requested: language, default: language_repo.default_code)
        return unless row

        unless slug_row[:current]
          return Moved.new(slug: db[:slugs].where(post_id: row[:id], current: true).get(:slug))
        end

        PublicPost.new(
          id: row[:id], slug:, language: row[:language_code],
          fallback: row[:language_code] != language,
          title: row[:title], lead: row[:lead], body: row[:body], abstract: row[:abstract],
          published_at: row[:published_at],
          image: post_image.image(row[:image_data]), image_alt: row[:image_alt],
          edited_at: edited_at(row[:translation_id], after: row[:published_at]),
          tags: tags_for([row[:id]], language:).fetch(row[:id], []),
          languages: published_languages(now:, ids: [row[:id]]).fetch(row[:id], [])
        )
      end

      # The latest public posts in `language`, for its feed.
      #
      # @return [Array<Entry>] newest first
      def latest(language:, now:, limit:)
        rows = public_posts(language:, now:).order(*NEWEST_FIRST).limit(limit).all
        rows.map { to_entry(_1, tags: []) }
      end

      # A public post as listed in the sitemap: its current slug and the
      # languages it is published in.
      SitemapEntry = Data.define(:slug, :languages, :published_at)

      # @return [Array<SitemapEntry>] every public post, newest first
      def sitemap(now:)
        languages = published_languages(now:)
        db[:posts]
          .join(:slugs, {post_id: :id, current: true})
          .where(Sequel[:posts][:id] => languages.keys)
          .order(Sequel.desc(Sequel[:posts][:published_at]))
          .select(Sequel[:posts][:id], Sequel[:slugs][:slug], Sequel[:posts][:published_at])
          .map { SitemapEntry.new(slug: _1[:slug], languages: languages[_1[:id]], published_at: _1[:published_at]) }
      end

      # @param language [String] language code, for example "pt-br"
      # @param now [Time] the current time, in UTC
      # @param page [Integer] 1-based page number
      # @param month [Date, nil] restrict to posts published in this month
      #   (any day of it). Months are UTC calendar months.
      # @param tag [String, nil] restrict to posts with this tag slug
      # @return [Listing]
      def listing(language:, now:, page:, month: nil, tag: nil)
        dataset = public_posts(language:, now:)
        dataset = in_month(dataset, month) if month
        dataset = with_tag(dataset, tag) if tag
        paginate(dataset, page:, language:)
      end

      # Full-text search over the published version of posts in `language`,
      # best matches first (FTS5 bm25 rank).
      #
      # @param query [Content::SearchQuery] a non-blank query
      # @return [Listing]
      def search(language:, now:, page:, query:)
        matches = db[:post_search]
          .where(Sequel.lit("post_search MATCH ?", query.to_fts))
          .select(:post_translation_id, Sequel.lit("rank").as(:rank))

        dataset = public_posts(language:, now:)
          .join(matches.as(:matches), {post_translation_id: Sequel[:post_translations][:id]})

        paginate(dataset, page:, language:,
                 order: [Sequel[:matches][:rank], Sequel.desc(Sequel[:posts][:published_at])])
      end

      # Months with at least one public post in `language`, newest first.
      #
      # @return [Array<Month>]
      def months(language:, now:)
        # Sequel stores SQLite datetimes as "YYYY-MM-DD HH:MM:SS", so the
        # first seven characters are the UTC year and month.
        key = Sequel.function(:substr, Sequel[:posts][:published_at], 1, 7)

        visible(languages: language, now:)
          .group(key)
          .select(key.as(:key), Sequel.function(:count, Sequel[:posts][:id]).as(:count))
          .order(Sequel.desc(:key))
          .map { |row| Month.new(month: Date.strptime(row[:key], "%Y-%m"), count: row[:count]) }
      end

      # Tags on at least one public post in `language`, sorted by name.
      #
      # @return [Array<Tag>]
      def tags_in_use(language:, now:)
        post_ids = visible(languages: language, now:).select(Sequel[:posts][:id])
        named_tags(language:)
          .where(Sequel[:tags][:id] => db[:post_tags].where(post_id: post_ids).select(:tag_id))
          .all
          .map { Tag.new(slug: _1[:slug], name: _1[:name]) }
          .sort_by { _1.name.downcase }
      end

      # @return [Tag, nil] the tag with this slug, named in `language`
      def find_tag(slug:, language:)
        row = named_tags(language:).where(Sequel[:tags][:slug] => slug).first
        Tag.new(slug: row[:slug], name: row[:name]) if row
      end

      private

      def db = posts.dataset.db

      # The one place that defines what readers may see: not deleted, not
      # scheduled, and a published version in one of `languages`.
      # Yields one row per (post, language).
      #
      # `languages` nil means every language.
      def visible(languages:, now:)
        join = {post_id: :id}
        join[:language_code] = languages if languages
        db[:posts]
          .join(:post_translations, join)
          .join(:post_versions, {id: Sequel[:post_translations][:published_version_id]})
          .where(Sequel[:posts][:deleted_at] => nil)
          .where { Sequel[:posts][:published_at] <= now }
      end

      # Languages each visible post is published in, in display order.
      #
      # @return [Hash{Integer => Array<String>}] post id => language codes
      def published_languages(now:, ids: nil)
        dataset = ids ? db[:posts].where(Sequel[:posts][:id] => ids) : db[:posts]
        dataset
          .join(:post_translations, {post_id: :id})
          .join(:languages, {code: :language_code})
          .where(Sequel[:posts][:deleted_at] => nil)
          .where { Sequel[:posts][:published_at] <= now }
          .exclude(Sequel[:post_translations][:published_version_id] => nil)
          .order(Sequel[:languages][:position], Sequel[:languages][:code])
          .select(Sequel[:posts][:id], Sequel[:post_translations][:language_code])
          .all
          .group_by { _1[:id] }
          .transform_values { |rows| rows.map { _1[:language_code] } }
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
            Sequel[:post_versions][:image_alt],
            Sequel[:posts][:image_data],
            Sequel[:posts][:published_at]
          )
      end

      def to_entry(row, tags:)
        Entry.new(**row.except(:image_data), image: post_image.image(row[:image_data]), tags:)
      end

      NEWEST_FIRST = [Sequel.desc(Sequel[:posts][:published_at]), Sequel.desc(Sequel[:posts][:id])].freeze

      def paginate(dataset, page:, language:, order: NEWEST_FIRST)
        total_pages = [(dataset.count.to_f / PER_PAGE).ceil, 1].max

        rows = dataset
          .order(*order)
          .limit(PER_PAGE, (page - 1) * PER_PAGE)
          .all

        tags = tags_for(rows.map { _1[:id] }, language:)
        entries = rows.map { |row| to_entry(row, tags: tags.fetch(row[:id], [])) }

        Listing.new(entries:, page:, total_pages:)
      end

      def in_month(dataset, month)
        first = Time.utc(month.year, month.month, 1)
        following = month.next_month
        last = Time.utc(following.year, following.month, 1)

        dataset
          .where { Sequel[:posts][:published_at] >= first }
          .where { Sequel[:posts][:published_at] < last }
      end

      def with_tag(dataset, slug)
        tagged = db[:post_tags].join(:tags, {id: :tag_id}).where(Sequel[:tags][:slug] => slug).select(:post_id)
        dataset.where(Sequel[:posts][:id] => tagged)
      end

      # Publication time of the latest non-minor edit published after the
      # post's publication date, for the "edited on" note.
      #
      # The translation's first published version is the original, not an
      # edit: a post written today with an earlier date shows no note.
      def edited_at(translation_id, after:)
        published = db[:post_versions]
          .where(post_translation_id: translation_id)
          .exclude(published_at: nil)
          .order(:published_at, :id)
          .select(:published_at, :minor)
          .all
          .drop(1)

        published.reject { _1[:minor] }.map { _1[:published_at] }.select { _1 > after }.max
      end

      # Tags with their name in `language`, falling back to the default
      # language, then to the slug. Selects :id, :slug and :name.
      def named_tags(language:)
        db[:tags]
          .left_join(Sequel[:tag_names].as(:localized),
                     {tag_id: Sequel[:tags][:id], language_code: language})
          .left_join(Sequel[:tag_names].as(:fallback),
                     {tag_id: Sequel[:tags][:id], language_code: language_repo.default_code})
          .select(
            Sequel[:tags][:id],
            Sequel[:tags][:slug],
            Sequel.function(:coalesce, Sequel[:localized][:name], Sequel[:fallback][:name],
                            Sequel[:tags][:slug]).as(:name)
          )
      end

      # Tags of several posts at once (avoids one query per post).
      #
      # @return [Hash{Integer => Array<Tag>}] post id => tags, sorted by name
      def tags_for(post_ids, language:)
        return {} if post_ids.empty?

        named_tags(language:)
          .join(:post_tags, {tag_id: Sequel[:tags][:id]})
          .where(Sequel[:post_tags][:post_id] => post_ids)
          .select_append(Sequel[:post_tags][:post_id])
          .all
          .group_by { _1[:post_id] }
          .transform_values { |rows| rows.map { Tag.new(slug: _1[:slug], name: _1[:name]) }.sort_by(&:name) }
      end
    end
  end
end
