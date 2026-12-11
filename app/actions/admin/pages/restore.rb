# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Pages
        # Restores a soft-deleted page.
        class Restore < Crisantemo::AdminAction
          include Deps["content.page_editor"]

          def handle(request, response)
            id = request.params[:id].to_i
            code = page_editor.restore(id).success? ? "notice=restored" : "error=not_found"
            response.redirect_to(admin_path(request, "/pages/#{id}?#{code}"))
          end
        end
      end
    end
  end
end
