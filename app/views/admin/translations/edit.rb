# frozen_string_literal: true

module Crisantemo
  module Views
    module Admin
      module Translations
        # Editor for one translation of a post.
        class Edit < Crisantemo::AdminView
          include Deps["repos.settings_repo", "content.post_image"]

          expose :post, decorate: false

          # The post's image, shown read-only above its description.
          expose :current_image, decorate: false do |post|
            post_image.image(post.image_data)
          end
          expose :language, decorate: false
          expose :translation, decorate: false
          expose :form, decorate: false

          expose :format_time, decorate: false do
            zone = settings_repo.site.time_zone
            ->(time) { time && Web::LocalTime.input(time, zone).tr("T", " ") }
          end

          expose :page_title, layout: true do |post, language|
            "#{language.name}: #{post.slug}"
          end
        end
      end
    end
  end
end
