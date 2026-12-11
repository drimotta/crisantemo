# frozen_string_literal: true

module Crisantemo
  module Views
    module Posts
      # Renders a post's public page.
      class Show < Crisantemo::Views::ContentView
        expose :post, decorate: false

        expose :document, decorate: false do |post|
          post
        end
      end
    end
  end
end
