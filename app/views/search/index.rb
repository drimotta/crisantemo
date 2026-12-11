# frozen_string_literal: true

module Crisantemo
  module Views
    module Search
      # Renders the search form and, when there is a query, its results.
      class Index < Crisantemo::Views::ListingView
        expose :query, decorate: false

        # nil without a query: the template then shows only the form.
        expose :listing, decorate: false

        expose :entries do |listing|
          next [] unless listing

          listing.entries.map { |entry|
            {entry:, summary: excerpt.call(abstract: entry.abstract, body: entry.body)}
          }
        end

        # Pagination links keep the query: "/search?q=...&page=N".
        expose :listing_path do |query|
          "/search"
        end

        expose :page_query do |query|
          "q=#{Rack::Utils.escape(query.text)}"
        end

        expose :page_title, layout: true do |context:|
          context.i18n.translate("search.title")
        end

        expose :canonical_query, layout: true do |query|
          "?q=#{Rack::Utils.escape(query.text)}" unless query.blank?
        end
      end
    end
  end
end
