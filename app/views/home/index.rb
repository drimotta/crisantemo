# frozen_string_literal: true

module Crisantemo
  module Views
    module Home
      # Renders one page of the index.
      class Index < Crisantemo::Views::ListingView
        expose :listing_path do
          "/"
        end
      end
    end
  end
end
