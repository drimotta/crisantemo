# frozen_string_literal: true

module Crisantemo
  module Actions
    module Feeds
      # /feed (and /feed/{lang}): the Atom feed of the latest public posts
      # in a language.
      class Atom < Crisantemo::Action
        include Deps["repos.post_repo", "repos.settings_repo", "clock", builder: "feeds.atom"]

        # Entries per feed.
        LIMIT = 20

        def handle(request, response)
          language = language(request)
          site = settings_repo.site
          base = request.base_url

          response.headers["Content-Type"] = "application/atom+xml; charset=utf-8"
          response.body = builder.call(
            entries: post_repo.latest(language:, now: clock.call, limit: LIMIT),
            language:,
            title: site.title(language),
            author: site.copyright_holder.empty? ? site.title(language) : site.copyright_holder,
            self_url: base + localized_path(request, "/feed"),
            home_url: base + localized_path(request, "/"),
            post_url: ->(slug) { base + localized_path(request, "/#{slug}") }
          )
        end
      end
    end
  end
end
