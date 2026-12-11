# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Posts
        # Restores a soft-deleted post.
        class Restore < Crisantemo::AdminAction
          include Deps["content.post_editor"]

          def handle(request, response)
            id = request.params[:id].to_i
            code = post_editor.restore(id).success? ? "notice=restored" : "error=not_found"
            response.redirect_to(admin_path(request, "/posts/#{id}?#{code}"))
          end
        end
      end
    end
  end
end
