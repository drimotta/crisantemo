# frozen_string_literal: true

module Crisantemo
  # Routes, relative to the mount path. Every public route also answers with
  # a language suffix, handled before routing by Web::LanguageSuffix.
  #
  # The first segments used here ("admin", "archive", "tags", "search",
  # "feed", ...) are reserved and can't be used as slugs.
  class Routes < Hanami::Routes
    root to: "home.index"

    # --- admin (English only, no language suffix) ---
    get "/admin", to: "admin.dashboard.show"
    get "/admin/sign-in", to: "admin.sessions.new"
    post "/admin/sign-in", to: "admin.sessions.create"
    post "/admin/sign-out", to: "admin.sessions.destroy"

    # --- public ---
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
