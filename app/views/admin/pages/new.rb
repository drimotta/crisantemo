# frozen_string_literal: true

module Crisantemo
  module Views
    module Admin
      module Pages
        # Form for a new static page.
        class New < Crisantemo::AdminView
          expose :form, decorate: false

          expose :page_title, layout: true do
            "New page"
          end
        end
      end
    end
  end
end
