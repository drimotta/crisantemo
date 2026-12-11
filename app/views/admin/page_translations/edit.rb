# frozen_string_literal: true

module Crisantemo
  module Views
    module Admin
      module PageTranslations
        # Editor for one translation of a static page.
        class Edit < Crisantemo::AdminView
          expose :static_page, decorate: false do |page|
            page
          end

          expose :page, decorate: false
          expose :language, decorate: false
          expose :form, decorate: false

          expose :page_title, layout: true do |page, language|
            "#{language.name}: #{page.slug}"
          end
        end
      end
    end
  end
end
