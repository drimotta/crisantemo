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

        expose :og_type, layout: true do
          "article"
        end

        expose :share_image, layout: true, decorate: false do |post|
          [post.image, post.image_alt] if post.image
        end

        # The URL readers share: this post in the current interface language.
        expose :share_url do |post, context:|
          context.localized_url("/#{post.slug}")
        end

        # Bluesky's compose intent, prefilled with the title and URL. A plain
        # link: no third-party script is loaded.
        expose :bluesky_url do |post, share_url|
          "https://bsky.app/intent/compose?#{URI.encode_www_form(text: "#{post.title} #{share_url}")}"
        end
      end
    end
  end
end
