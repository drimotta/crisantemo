# frozen_string_literal: true

module Crisantemo
  module Views
    module Admin
      module Languages
        # The languages list and the add-language form.
        class Index < Crisantemo::AdminView
          expose :languages, decorate: false
          expose :new_language, decorate: false

          expose :page_title, layout: true do
            "Languages"
          end
        end
      end
    end
  end
end
