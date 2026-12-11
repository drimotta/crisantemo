# frozen_string_literal: true

module Crisantemo
  module Actions
    module Archives
      # Posts published in one month: /archive/{yyyy}/{mm}.
      #
      # An empty month is a 404 rather than an empty page, so only months
      # that the sidebar links to exist.
      class Month < Crisantemo::Action
        include Deps["repos.post_repo", "clock"]

        YEAR = /\A\d{4}\z/
        MONTH = /\A(0[1-9]|1[0-2])\z/

        def handle(request, response)
          year = request.params[:year]
          month = request.params[:month]
          halt 404 unless year.to_s.match?(YEAR) && month.to_s.match?(MONTH)

          first_day = Date.new(Integer(year, 10), Integer(month, 10), 1)
          listing = post_repo.listing(language: language(request), now: clock.call,
                                      page: page_param(request), month: first_day)
          halt 404 if listing.out_of_range? || listing.entries.empty?

          response[:listing] = listing
          response[:month] = first_day
        end
      end
    end
  end
end
