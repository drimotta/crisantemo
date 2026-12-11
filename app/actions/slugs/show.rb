# frozen_string_literal: true

module Crisantemo
  module Actions
    module Slugs
      # Resolves /{slug} to a post or a static page (they share one slug
      # namespace). Old post slugs answer with a 301 to the current one,
      # keeping the language suffix.
      class Show < Crisantemo::Action
        include Deps[
          "repos.post_repo", "repos.page_repo", "clock",
          post_view: "views.posts.show",
          page_view: "views.pages.show"
        ]

        def handle(request, response)
          slug = request.params[:slug]

          case post_repo.find_public(slug:, language: language(request), now: clock.call)
          in Repos::PostRepo::Moved(slug: current)
            response.redirect_to(localized_path(request, "/#{current}"), status: 301)
          in Repos::PostRepo::PublicPost => post
            response.render(post_view, post:)
          else
            page = page_repo.find_public(slug:, language: language(request))
            halt 404 unless page

            response.render(page_view, page:)
          end
        end
      end
    end
  end
end
