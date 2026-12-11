# frozen_string_literal: true

module Crisantemo
  module Views
    module Tags
      # Renders one page of a tag archive.
      class Show < Crisantemo::Views::ListingView
        expose :tag, decorate: false

        expose :listing_path do |tag|
          "/tags/#{tag.slug}"
        end

        expose :page_title, layout: true do |tag|
          tag.name
        end
      end
    end
  end
end
