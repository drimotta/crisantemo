# frozen_string_literal: true

module Crisantemo
  module Views
    module Admin
      module Dashboard
        # The admin home.
        class Show < Crisantemo::AdminView
          expose :page_title, layout: true do
            "Dashboard"
          end
        end
      end
    end
  end
end
