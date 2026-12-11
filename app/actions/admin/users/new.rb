# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Users
        # Form for a new admin user.
        class New < Crisantemo::AdminAction
          def handle(_request, response)
            response[:user] = {display_name: "", email: ""}
          end
        end
      end
    end
  end
end
