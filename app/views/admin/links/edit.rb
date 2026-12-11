# frozen_string_literal: true

module Crisantemo
  module Views
    module Admin
      module Links
        # Editor for the sidebar or footer links.
        class Edit < Crisantemo::AdminView
          expose :area
          expose :rows, decorate: false
          expose :pages, decorate: false
          expose :languages, decorate: false

          expose :page_title, layout: true do |area|
            "#{area.capitalize} links"
          end
        end
      end
    end
  end
end
