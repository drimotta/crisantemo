# frozen_string_literal: true

module Crisantemo
  module Views
    module Admin
      module Tags
        # Rename and merge forms for one tag.
        class Edit < Crisantemo::AdminView
          expose :tag, decorate: false

          # Named apart from `tag`, which templates resolve to Hanami's HTML
          # tag builder.
          expose :current_tag, decorate: false do |tag|
            tag
          end

          expose :form, decorate: false
          expose :others, decorate: false
          expose :languages, decorate: false

          expose :page_title, layout: true do |tag|
            "Tag: #{tag.slug}"
          end
        end
      end
    end
  end
end
