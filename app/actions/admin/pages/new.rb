# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Pages
        # Form for a new static page (its content in the default language).
        class New < Crisantemo::AdminAction
          def handle(_request, response)
            response[:form] = {slug: "", title: "", lead: "", body: ""}
          end
        end
      end
    end
  end
end
