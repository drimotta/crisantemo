# frozen_string_literal: true

module Crisantemo
  module Views
    module Admin
      module Pages
        # Lists static pages.
        class Index < Crisantemo::AdminView
          expose :pages, decorate: false

          expose :page_title, layout: true do
            "Pages"
          end
        end
      end
    end
  end
end
