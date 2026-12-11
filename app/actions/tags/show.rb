# frozen_string_literal: true

module Crisantemo
  module Actions
    module Tags
      # Posts with one tag: /tags/{slug}. A tag with no public posts in the
      # current language is a 404, like an empty month.
      class Show < Crisantemo::Action
        include Deps["repos.post_repo", "clock"]

        def handle(request, response)
          tag = post_repo.find_tag(slug: request.params[:slug], language: language(request))
          halt 404 unless tag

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
