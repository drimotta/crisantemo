# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Translations
        # Publishes a translation's newest version (`minor=1` for a minor
        # edit, which doesn't change the "edited on" note), then returns to
        # the translation page, or to the post edit page with
        # `return_to=post`.
        class Publish < Crisantemo::AdminAction
          include Deps["content.post_editor"]

          def handle(request, response)
            id = request.params[:id].to_i
            code = request.params[:language].to_s
            result = post_editor.publish(id, language: code, minor: request.params[:minor] == "1")

            query = result.success? ? "notice=published" : "error=not_found"
            # return_to=post: published from the post edit page, back there.
            page = request.params[:return_to] == "post" ? "/posts/#{id}" : "/posts/#{id}/#{code}"
            response.redirect_to(admin_path(request, "#{page}?#{query}"))
          end
        end
      end
    end
  end
end
