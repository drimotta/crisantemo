# frozen_string_literal: true

module Crisantemo
  module Views
    module Admin
      module Sessions
        # The sign-in form.
        class New < Crisantemo::AdminView
          expose :error
          expose :email

          expose :page_title, layout: true do
            "Sign in"
          end
        end
      end
    end
  end
end
