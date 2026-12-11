# frozen_string_literal: true

module Crisantemo
  module Views
    module Admin
      module Posts
        # A post's overview.
        class Show < Crisantemo::AdminView
          include Deps["repos.settings_repo", "repos.language_repo", "content.post_image"]

          expose :post, decorate: false

          # The saved image, shown beside the field that replaces it.
          expose :current_image, decorate: false do |post|
            post_image.image(post.image_data)
          end
          expose :form, decorate: false
          expose :languages, decorate: false

          # The language the form's text belongs to, and its translation
          # (nil for a post without one), for the publishing section.
          expose :main_language, decorate: false do |post, languages|
            code = post.main_language(language_repo.default_code) || language_repo.default_code
            languages.find { _1.code == code } || language_repo.all.find { _1.code == code }
          end

          expose :main_translation, decorate: false do |post, main_language|
            post.translations[main_language&.code]
          end

          expose :time_zone do
            settings_repo.site.time_zone
          end

          expose :page_title, layout: true do |post|
            "Post: #{post.slug}"
          end
        end
      end
    end
  end
end
