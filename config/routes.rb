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

    # Forms post to plain URLs (no method override), so admin works
    # without scripts.
    get "/admin/users", to: "admin.users.index"
    get "/admin/users/new", to: "admin.users.new"
    post "/admin/users", to: "admin.users.create"
    get "/admin/users/:id/edit", to: "admin.users.edit"
    post "/admin/users/:id", to: "admin.users.update"
    post "/admin/users/:id/delete", to: "admin.users.delete"

    get "/admin/posts", to: "admin.posts.index"
    get "/admin/posts/new", to: "admin.posts.new"
    post "/admin/posts", to: "admin.posts.create"
    get "/admin/posts/:id", to: "admin.posts.show"
    post "/admin/posts/:id", to: "admin.posts.update"
    post "/admin/posts/:id/delete", to: "admin.posts.delete"
    post "/admin/posts/:id/restore", to: "admin.posts.restore"
    # Before the :language routes, which would take "unpublish" for a code.
    post "/admin/posts/:id/unpublish", to: "admin.posts.unpublish"
    get "/admin/posts/:id/:language", to: "admin.translations.edit"
    post "/admin/posts/:id/:language", to: "admin.translations.save"
    post "/admin/posts/:id/:language/publish", to: "admin.translations.publish"
    get "/admin/posts/:id/:language/preview", to: "admin.translations.preview"
    post "/admin/markdown-preview", to: "admin.markdown_previews.create"
    get "/admin/pages", to: "admin.pages.index"
    get "/admin/pages/new", to: "admin.pages.new"
    post "/admin/pages", to: "admin.pages.create"
    get "/admin/pages/:id", to: "admin.pages.show"
    post "/admin/pages/:id", to: "admin.pages.update"
    post "/admin/pages/:id/delete", to: "admin.pages.delete"
    post "/admin/pages/:id/restore", to: "admin.pages.restore"
    get "/admin/pages/:id/:language", to: "admin.page_translations.edit"
    post "/admin/pages/:id/:language", to: "admin.page_translations.save"

    get "/admin/tags", to: "admin.tags.index"
    get "/admin/tags/new", to: "admin.tags.new"
    get "/admin/tags/suggestions", to: "admin.tags.suggestions"
    post "/admin/tags", to: "admin.tags.create"
    get "/admin/tags/:id/edit", to: "admin.tags.edit"
    post "/admin/tags/:id", to: "admin.tags.update"
    post "/admin/tags/:id/merge", to: "admin.tags.merge"

    get "/admin/settings", to: "admin.settings.show"
    post "/admin/settings", to: "admin.settings.update"
    get "/admin/settings/languages", to: "admin.languages.index"
    post "/admin/settings/languages", to: "admin.languages.update"
    post "/admin/settings/languages/new", to: "admin.languages.create"
    get "/admin/settings/links/:area", to: "admin.links.edit"
    post "/admin/settings/links/:area", to: "admin.links.update"

    get "/admin/versions/:id", to: "admin.versions.show"
    post "/admin/versions/:id/restore", to: "admin.versions.restore"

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
