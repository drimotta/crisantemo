# frozen_string_literal: true

module Crisantemo
  module Actions
    module Tags
      # Posts with one tag: /tags/{slug}. A tag with no public posts in the
      # current language is a 404, like an empty month. The slug of a merged
      # tag redirects (301) to the tag it was merged into.
      class Show < Crisantemo::Action
        include Deps["repos.post_repo", "repos.tag_repo", "clock"]

        def handle(request, response)
          slug = request.params[:slug].to_s
          tag = post_repo.find_tag(slug:, language: language(request))
          unless tag
            target = tag_repo.redirect_for(slug)
            response.redirect_to(localized_path(request, "/tags/#{target}"), status: 301) if target
            halt 404
          end

          listing = post_repo.listing(language: language(request), now: clock.call,
                                      page: page_param(request), tag: tag.slug)
          halt 404 if listing.out_of_range? || listing.entries.empty?

          response[:listing] = listing
          response[:tag] = tag
        end
      end
    end
  end
end
