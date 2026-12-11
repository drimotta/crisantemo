# frozen_string_literal: true

module Crisantemo
  module Actions
    module Home
      # The index: public posts in the current language, newest first.
      #
      # `?page=N` must be a positive integer within range; anything else is
      # a 404, so crawlers can't generate endless empty pages.
      class Index < Crisantemo::Action
        include Deps["repos.post_repo", "clock"]

        PAGE_PARAM = /\A[1-9]\d{0,6}\z/

        def handle(request, response)
          page = parse_page(request.params[:page])
          halt 404 unless page

          listing = post_repo.listing(language: language(request), now: clock.call, page:)
          halt 404 if listing.out_of_range?

          response[:listing] = listing
        end

        private

        # @return [Integer, nil] nil when the value is not a valid page number
        def parse_page(value)
          return 1 if value.nil?

          Integer(value, 10) if value.to_s.match?(PAGE_PARAM)
        end
      end
    end
  end
end
