# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Users
        # Deletes an admin user, unless it is the last one.
        class Delete < Crisantemo::AdminAction
          include Deps["auth.users"]

          def handle(request, response)
            result = users.delete(request.params[:id].to_i)

            query = if result.success? then "notice=deleted"
                    elsif result.failure == :last_user then "error=last_user"
                    else "error=not_found"
                    end
            response.redirect_to(admin_path(request, "/users?#{query}"))
          end
        end
      end
    end
  end
end
