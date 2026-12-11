# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Tags
        # Merges a tag into another (`into`): its posts move over and its
        # URL redirects to the target.
        class Merge < Crisantemo::AdminAction
          include Deps["content.tag_editor"]

          def handle(request, response)
            result = tag_editor.merge(request.params[:id].to_i, into: request.params[:into].to_i)
            query = result.success? ? "notice=merged" : "error=not_found"
            response.redirect_to(admin_path(request, "/tags?#{query}"))
          end
        end
      end
    end
  end
end
