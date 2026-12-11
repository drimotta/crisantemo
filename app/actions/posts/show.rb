# frozen_string_literal: true

module Crisantemo
  module Actions
    module Posts
      # A post's public page. Old slugs answer with a 301 to the current one,
      # keeping the language suffix.
      class Show < Crisantemo::Action
        include Deps["repos.post_repo", "clock"]

        def handle(request, response)
          result = post_repo.find_public(slug: request.params[:slug], language: language(request),
                                         now: clock.call)

          case result
          in Repos::PostRepo::Moved(slug:)
            response.redirect_to(localized_path(request, "/#{slug}"), status: 301)
          in Repos::PostRepo::PublicPost
            response[:post] = result
          else
            halt 404
          end
        end
      end
    end
  end
end
