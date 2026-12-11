# frozen_string_literal: true

module Crisantemo
  module Views
    module Admin
      module Tags
        # Form for a new tag.
        class New < Crisantemo::AdminView
          expose :form, decorate: false
          expose :languages, decorate: false

          expose :page_title, layout: true do
            "New tag"
          end
        end
      end
    end
  end
end
