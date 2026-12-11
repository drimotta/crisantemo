# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Posts
        # Returns a post to the draft state in every language
        # (Content::PostEditor#unpublish), then goes back to its edit page.
        class Unpublish < Crisantemo::AdminAction
          include Deps["content.post_editor"]

          def handle(request, response)
            id = request.params[:id].to_i
            code = post_editor.unpublish(id).success? ? "notice=unpublished" : "error=not_found"
            response.redirect_to(admin_path(request, "/posts/#{id}?#{code}"))
          end
        end
      end
    end
  end
end
