# frozen_string_literal: true

module Crisantemo
  # Routes, relative to the mount path. Every public route also answers with
  # a language suffix, handled before routing by Web::LanguageSuffix.
  class Routes < Hanami::Routes
    root to: "home.index"

    # Must stay last: a single segment that matched no other route is a slug.
    get "/:slug", to: "posts.show", as: :post
  end
end
