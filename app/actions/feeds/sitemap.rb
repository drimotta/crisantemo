# frozen_string_literal: true

module Crisantemo
  module Actions
    module Feeds
      # /sitemap.xml: every public URL in every language it exists in.
      class Sitemap < Crisantemo::Action
        include Deps["repos.post_repo", "repos.page_repo", "repos.language_repo", "clock",
                     builder: "feeds.sitemap"]

        def handle(request, response)
          languages = language_repo.all.select(&:enabled).map(&:code)
          base = request.base_url

          response.headers["Content-Type"] = "application/xml; charset=utf-8"
          response.body = builder.call(
            languages:,
            documents: post_repo.sitemap(now: clock.call) + page_repo.sitemap,
            url: ->(path, language) { base + localized_path(request, path, language:) }
          )
        end
      end
    end
  end
end
