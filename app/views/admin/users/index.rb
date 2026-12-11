# frozen_string_literal: true

module Crisantemo
  module Views
    module Admin
      module Users
        # Lists admin users.
        class Index < Crisantemo::AdminView
          expose :users, decorate: false

          expose :page_title, layout: true do
            "Users"
          end
        end
      end
    end
  end
end
