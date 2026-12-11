# auto_register: false
# frozen_string_literal: true

module Crisantemo
  module Views
    # Base for views that render a paginated list of posts (index, month
    # and tag archives, search). Subclasses expose `listing_path`, the
    # route path that pagination and the canonical URL are built from.
    #
    # Templates render the list with the "shared/listing" partial.
    class ListingView < Crisantemo::View
      include Deps["content.excerpt"]

      # Each entry with its plain-text summary (abstract or first paragraph).
      expose :entries do |listing|
        listing.entries.map { |entry|
          {entry:, summary: excerpt.call(abstract: entry.abstract, body: entry.body)}
        }
      end

      expose :listing, decorate: false

      expose :canonical_path, layout: true do |listing_path|
        listing_path
      end

      # Each page of a listing is its own canonical URL.
      expose :canonical_query, layout: true do |listing|
        "?page=#{listing.page}" if listing.page > 1
      end
    end
  end
end
