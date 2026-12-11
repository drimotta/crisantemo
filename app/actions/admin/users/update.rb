# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Users
        # Updates an admin user. A blank password keeps the current one.
        class Update < Crisantemo::AdminAction
          include Deps["auth.users", view: "views.admin.users.edit"]

          def handle(request, response)
            id = request.params[:id].to_i
            halt 404 unless users.find(id)

            attrs = {display_name: request.params[:display_name].to_s, email: request.params[:email].to_s}
            result = users.update(id, **attrs, password: request.params[:password].to_s)

            if result.success?
              response.redirect_to(admin_path(request, "/users?notice=saved"))
            else
              response.status = 422
              response.render(view, user: attrs.merge(id:), errors: result.failure)
            end
          end
        end
      end
    end
  end
end
