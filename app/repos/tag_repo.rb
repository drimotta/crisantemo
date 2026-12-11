# frozen_string_literal: true

module Crisantemo
  module Repos
    # Tags as the admin panel sees them, and redirects of merged tags.
    class TagRepo < Crisantemo::DB::Repo
      # A tag with its names by language code and how many posts use it.
      Tag = Data.define(:id, :slug, :names, :post_count)

      # @return [Array<Tag>] by slug
      def all
        names = db[:tag_names].all.group_by { _1[:tag_id] }
        counts = db[:post_tags].group_and_count(:tag_id).all.to_h { [_1[:tag_id], _1[:count]] }
        db[:tags].order(:slug).all.map { |row| to_tag(row, names, counts) }
      end

      # @return [Tag, nil]
      def find(id)
        row = db[:tags].where(id:).first
        return unless row

        to_tag(row, db[:tag_names].where(tag_id: id).all.group_by { _1[:tag_id] },
               {id => db[:post_tags].where(tag_id: id).count})
      end

      # Existing tag slugs containing `query`, for the post editor's tag
      # suggestions. Slugs starting with the query come first; each group
      # is sorted by slug.
      #
      # @param query [String] what the admin typed; case and surrounding
      #   spaces are ignored
      # @param limit [Integer] the most slugs returned
      # @return [Array<String>] empty for a blank query
      # @example
      #   tag_repo.search("rub") # => ["ruby", "ruby-on-rails"]
      def search(query, limit: 10)
        term = query.to_s.strip.downcase
        return [] if term.empty?

        # escape_like keeps % and _ typed by the admin from acting as
        # wildcards.
        escaped = db[:tags].escape_like(term)
        db[:tags].where(Sequel.like(:slug, "%#{escaped}%"))
          .order(Sequel.case({Sequel.like(:slug, "#{escaped}%") => 0}, 1), :slug)
          .limit(limit).select_map(:slug)
      end

      # @param slug [String] a slug that may belong to a merged tag
      # @return [String, nil] the slug of the tag it now redirects to
      def redirect_for(slug)
        db[:tag_redirects].join(:tags, {id: :tag_id}).where(Sequel[:tag_redirects][:slug] => slug)
          .get(Sequel[:tags][:slug])
      end

      private

      def db = tags.dataset.db

      def to_tag(row, names, counts)
        Tag.new(id: row[:id], slug: row[:slug],
                names: names.fetch(row[:id], []).to_h { [_1[:language_code], _1[:name]] },
                post_count: counts.fetch(row[:id], 0))
      end
    end
  end
end
