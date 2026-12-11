# frozen_string_literal: true

module Crisantemo
  module Actions
    module Home
      # The index: public posts in the current language, newest first.
      class Index < Crisantemo::Action
        include Deps["repos.post_repo", "clock"]

        def handle(request, response)
          listing = post_repo.listing(language: language(request), now: clock.call,
                                      page: page_param(request))
          halt 404 if listing.out_of_range?

          response[:listing] = listing
        end
      end
    end
  end
end
