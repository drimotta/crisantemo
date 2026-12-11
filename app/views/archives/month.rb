# frozen_string_literal: true

module Crisantemo
  module Views
    module Archives
      # Renders one page of a month archive.
      class Month < Crisantemo::Views::ListingView
        expose :month, decorate: false

        expose :listing_path do |month|
          format("/archive/%04d/%02d", month.year, month.month)
        end

        # "March 2026", "março de 2026": also the page heading.
        expose :page_title, layout: true do |month, context:|
          context.i18n.localize(month, format: :month)
        end
      end
    end
  end
end
