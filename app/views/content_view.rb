# auto_register: false
# frozen_string_literal: true

module Crisantemo
  module Views
    # Base for views that show one translated document (a post or a static
    # page) exposed as `document`. Handles the rendered body, the title,
    # and the language fallback (Content::LanguageFallback): notice text and
    # a canonical URL in the language shown.
    class ContentView < Crisantemo::View
      include Deps["content.markdown", "content.excerpt", "repos.language_repo"]

      expose :alternate_languages, layout: true do |document|
        document.languages
      end

      expose :meta_description, layout: true do |document|
        excerpt.call(abstract: document.abstract, body: document.body)
      end

      # Rendered and sanitized by Content::Markdown, so marked safe here.
      expose :body_html do |document|
        markdown.call(document.body).html_safe
      end

      expose :page_title, layout: true do |document|
        document.title
      end

      # The language actually shown is the canonical one: a fallback page
      # points search engines to the translation actually shown.
      expose :canonical_language, layout: true do |document|
        document.language
      end

      expose :canonical_path, layout: true do |document|
        "/#{document.slug}"
      end

      # Name of the requested language, for the fallback notice; nil when
      # the requested translation exists.
      expose :requested_language_name do |document, context:|
        next unless document.fallback?

        code = context.language
        language_repo.all.find { _1.code == code }&.name || code
      end
    end
  end
end
