# auto_register: false
# frozen_string_literal: true

require "hanami/view"

module Crisantemo
  # Base view. Declares the values the layout needs, with defaults that
  # page views override.
  class View < Hanami::View
    # Page-specific part of the <title>; nil shows only the site title.
    expose :page_title, layout: true do
      nil
    end

    # Route path of the canonical URL (the mount path and language suffix
    # are added by the layout).
    expose :canonical_path, layout: true do
      "/"
    end

    # Language of the canonical URL; differs from the interface language
    # when a post falls back to another language.
    expose :canonical_language, layout: true do |context:|
      context.language
    end

    # Query string appended to the canonical URL, such as "?page=2".
    expose :canonical_query, layout: true do
      nil
    end

    # Languages this page exists in, for hreflang alternates. nil means
    # every enabled language (listings exist in all of them).
    expose :alternate_languages, layout: true do
      nil
    end

    # <meta name="description"> and og:description; nil uses the site
    # description.
    expose :meta_description, layout: true do
      nil
    end

    # Open Graph type: "article" for posts, "website" otherwise.
    expose :og_type, layout: true do
      "website"
    end

    # The image link previews show, with its alt text: a post's image, nil
    # elsewhere. A Content::PostImage::Image and a String.
    expose :share_image, layout: true, decorate: false do
      nil
    end
  end
end
