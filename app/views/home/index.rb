# frozen_string_literal: true

module Crisantemo
  module Views
    module Home
      # Renders one page of the index.
      class Index < Crisantemo::View
        include Deps["content.excerpt"]

        # Each entry with its plain-text summary (abstract or first paragraph).
        expose :entries do |listing|
          listing.entries.map { |entry|
            {entry:, summary: excerpt.call(abstract: entry.abstract, body: entry.body)}
          }
        end

        expose :listing, decorate: false

        # Each page of the index is its own canonical URL.
        expose :canonical_query, layout: true do |listing|
          "?page=#{listing.page}" if listing.page > 1
        end
      end
    end
  end
end
