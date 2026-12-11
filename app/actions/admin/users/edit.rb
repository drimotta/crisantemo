# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Users
        # Form for editing an admin user.
        class Edit < Crisantemo::AdminAction
          include Deps["auth.users"]

          def handle(request, response)
            user = users.find(request.params[:id].to_i)
            halt 404 unless user

            response[:user] = {id: user.id, display_name: user.display_name, email: user.email}
          end
        end
      end
    end
  end
end
