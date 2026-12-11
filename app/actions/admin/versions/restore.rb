# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Versions
        # Copies an old version into a new draft version.
        class Restore < Crisantemo::AdminAction
          include Deps["content.post_editor", "repos.admin_post_repo"]

          def handle(request, response)
            version = admin_post_repo.version(request.params[:id].to_i)
            halt 404 unless version

            post_editor.restore_version(version.id, user_id: current_user(response).id)
            response.redirect_to(admin_path(request, "/posts/#{version.post_id}/#{version.language}?notice=restored"))
          end
        end
      end
    end
  end
end
