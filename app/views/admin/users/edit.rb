# frozen_string_literal: true

module Crisantemo
  module Views
    module Admin
      module Users
        # Form for editing an admin user.
        class Edit < Crisantemo::AdminView
          expose :user, decorate: false

          expose :page_title, layout: true do
            "Edit user"
          end
        end
      end
    end
  end
end
