# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Users
        # Lists admin users.
        class Index < Crisantemo::AdminAction
          include Deps["auth.users"]

          def handle(_request, response)
            response[:users] = users.all
          end
        end
      end
    end
  end
end
