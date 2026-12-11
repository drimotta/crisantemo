# frozen_string_literal: true

module Crisantemo
  module Views
    module Admin
      module Pages
        # A page's overview.
        class Show < Crisantemo::AdminView
          # Templates use `static_page`, not `page`: a template local that
          # shares a name with a view helper resolves to the helper (as
          # happened with `tag`), so generic names are avoided.
          expose :static_page, decorate: false do |page|
            page
          end

          expose :page, decorate: false
          expose :form, decorate: false
          expose :languages, decorate: false

          # Error statuses (404, 500) this page is configured for, when a
          # delete needs confirming; empty otherwise.
          expose :error_statuses, decorate: false

          expose :page_title, layout: true do |page|
            "Page: #{page.slug}"
          end
        end
      end
    end
  end
end
