# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Pages
        # Creates (and so publishes) a static page.
        class Create < Crisantemo::AdminAction
          include Deps["content.page_editor", view: "views.admin.pages.new"]

          def handle(request, response)
            form = %i[slug title lead body].to_h { [_1, request.params[_1].to_s] }
            result = page_editor.create(**form)

            if result.success?
              response.redirect_to(admin_path(request, "/pages/#{result.value!}?notice=created"))
            else
              response.status = 422
              response.render(view, form:, errors: result.failure)
            end
          end
        end
      end
    end
  end
end
