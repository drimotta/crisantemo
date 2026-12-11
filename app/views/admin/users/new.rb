# frozen_string_literal: true

module Crisantemo
  module Views
    module Admin
      module Users
        # Form for a new admin user.
        class New < Crisantemo::AdminView
          expose :user, decorate: false

          expose :page_title, layout: true do
            "New user"
          end
        end
      end
    end
  end
end
