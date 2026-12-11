# frozen_string_literal: true

module Crisantemo
  # Routes, relative to the mount path. Every public route also answers with
  # a language suffix, handled before routing by Web::LanguageSuffix.
  #
  # The first segments used here ("archive", "tags", ...) are reserved and
  # can't be used as slugs.
  class Routes < Hanami::Routes
    root to: "home.index"

    get "/archive/:year/:month", to: "archives.month"
    get "/tags/:slug", to: "tags.show"
    get "/search", to: "search.index"
    get "/feed", to: "feeds.atom"
    get "/sitemap.xml", to: "feeds.sitemap"
    get "/robots.txt", to: "feeds.robots"

    # Internal: only Web::ErrorPages can render through it.
    get "/__error", to: "errors.show"

    # Must stay last: a single segment that matched no other route is the
    # slug of a post or a static page.
    get "/:slug", to: "slugs.show"
  end
end
