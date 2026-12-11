# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Users
        # Creates an admin user; re-renders the form with errors (422).
        class Create < Crisantemo::AdminAction
          include Deps["auth.users", view: "views.admin.users.new"]

          def handle(request, response)
            attrs = {display_name: request.params[:display_name].to_s, email: request.params[:email].to_s}
            result = users.create(**attrs, password: request.params[:password].to_s)

            if result.success?
              response.redirect_to(admin_path(request, "/users?notice=created"))
            else
              response.status = 422
              response.render(view, user: attrs, errors: result.failure)
            end
          end
        end
      end
    end
  end
end
