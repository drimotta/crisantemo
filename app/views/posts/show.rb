# frozen_string_literal: true

module Crisantemo
  module Views
    module Posts
      # Renders a post's public page.
      class Show < Crisantemo::View
        include Deps["content.markdown", "repos.language_repo"]

        expose :post, decorate: false

        # Rendered and sanitized by Content::Markdown, so marked safe here.
        expose :body_html do |post|
          markdown.call(post.body).html_safe
        end

        expose :page_title, layout: true do |post|
          post.title
        end

        # The language actually shown is the canonical one: a fallback page
        # points search engines to the English original.
        expose :canonical_language, layout: true do |post|
          post.language
        end

        expose :canonical_path, layout: true do |post|
          "/#{post.slug}"
        end

        # Name of the requested language, for the fallback notice. Looked
        # up from the URL language, since the post itself is in English then.
        expose :requested_language_name do |post, context:|
          next unless post.fallback?

          code = context.language
          language_repo.all.find { _1.code == code }&.name || code
        end
      end
    end
  end
end
