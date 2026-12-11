# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Posts
        # Updates slug, publication date and tags.
        class Update < Crisantemo::AdminAction
          include Deps["content.post_editor", "repos.admin_post_repo", "repos.settings_repo",
                       "repos.language_repo", view: "views.admin.posts.show"]

          def handle(request, response)
            id = request.params[:id].to_i
            post = admin_post_repo.find(id)
            halt 404 unless post

            form = {slug: request.params[:slug].to_s, tags: request.params[:tags].to_s,
                    published_at: request.params[:published_at].to_s}
            published_at = Web::LocalTime.parse(form[:published_at], settings_repo.site.time_zone)
            result = post_editor.update(id, slug: form[:slug], tags: form[:tags], published_at:)

            if result.success?
              response.redirect_to(admin_path(request, "/posts/#{id}?notice=saved"))
            else
              response.status = 422
              response.render(view, post:, form:, errors: result.failure,
                                    languages: language_repo.all.select(&:enabled))
            end
          end
        end
      end
    end
  end
end
