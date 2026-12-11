# frozen_string_literal: true

module Crisantemo
  module Content
    # Decides whether a slug may be used by a post or a static page.
    #
    # Posts and pages share one namespace at the root of the app, so a slug
    # must not be used by any other post or page, current or old (old slugs
    # still redirect). Route names and language codes are reserved, since
    # they would shadow routes or be read as a language suffix.
    class SlugPolicy
      include Deps["relations.slugs", "relations.languages"]

      FORMAT = /\A[a-z0-9]+(?:-[a-z0-9]+)*\z/
      MAX_LENGTH = 100

      # First path segments used by routes (see config/routes.rb).
      RESERVED = %w[admin archive tags search feed sitemap sitemap-xml robots robots-txt assets error].freeze

      # @param slug [String]
      # @param post_id [Integer, nil] the post being edited, whose own
      #   slugs are allowed
      # @param page_id [Integer, nil] the page being edited
      # @return [String, nil] why the slug can't be used, or nil
      def problem(slug, post_id: nil, page_id: nil)
        return "must be filled" if slug.to_s.empty?
        return "must be at most #{MAX_LENGTH} characters" if slug.length > MAX_LENGTH
        return "may only contain lowercase letters, digits and single hyphens" unless FORMAT.match?(slug)
        return "is reserved" if RESERVED.include?(slug) || language_code?(slug)

        owner = slugs.where(slug:).one
        return if owner.nil?
        return if post_id && owner[:post_id] == post_id
        return if page_id && owner[:page_id] == page_id

        "is already used"
      end

      private

      def language_code?(slug)
        slug == Repos::LanguageRepo::FALLBACK_DEFAULT || languages.by_pk(slug).one
      end
    end
  end
end
