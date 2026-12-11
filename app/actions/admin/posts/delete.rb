# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Posts
        # Soft-deletes a post.
        class Delete < Crisantemo::AdminAction
          include Deps["content.post_editor"]

          def handle(request, response)
            id = request.params[:id].to_i
            code = post_editor.delete(id).success? ? "notice=deleted" : "error=not_found"
            response.redirect_to(admin_path(request, "/posts/#{id}?#{code}"))
          end
        end
      end
    end
  end
end
