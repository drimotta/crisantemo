# frozen_string_literal: true

module Crisantemo
  module Actions
    module Search
      # /search?q=... : full-text search in the current language, rate
      # limited per IP address (answers 429 beyond the limit).
      class Index < Crisantemo::Action
        include Deps["repos.post_repo", "clock", "rate_limiter"]

        # Searches allowed per IP address per minute.
        LIMIT = 30
        PERIOD = 60

        def handle(request, response)
          unless rate_limiter.allow?("search", request.ip.to_s, limit: LIMIT, period: PERIOD)
            halt 429
          end

          query = Content::SearchQuery.new(request.params[:q])
          response[:query] = query
          response[:listing] =
            unless query.blank?
              listing = post_repo.search(language: language(request), now: clock.call,
                                         page: page_param(request), query:)
              halt 404 if listing.out_of_range?
              listing
            end
        end
      end
    end
  end
end
