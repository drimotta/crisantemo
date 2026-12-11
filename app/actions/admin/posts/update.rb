# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Posts
        # Saves the post edit page: slug, publication date, tags and image
        # (replaced when a file is chosen, removed when "Remove the image"
        # is ticked) with the main translation's text, as a new draft
        # version when the text changed (Content::PostEditor#edit).
        class Update < Crisantemo::AdminAction
          include Deps["content.post_editor", "content.post_image", "repos.admin_post_repo",
                       "repos.settings_repo", "repos.language_repo", view: "views.admin.posts.show"]

          FIELDS = %i[slug published_at tags title image_alt abstract lead body].freeze

          def handle(request, response)
            id = request.params[:id].to_i
            post = admin_post_repo.find(id)
            halt 404 unless post

            form = FIELDS.to_h { [_1, request.params[_1].to_s] }
            published_at = Web::LocalTime.parse(form[:published_at], settings_repo.site.time_zone)
            image = post_image.from_form(post.image_data, upload: request.params[:image],
                                                          cached: request.params[:image_cache],
                                                          remove: request.params[:remove_image] == "1")
            language = post.main_language(language_repo.default_code) || language_repo.default_code
            result = post_editor.edit(id, **form.except(:published_at), published_at:, image:, language:,
                                          user_id: current_user(response).id)

            if result.success?
              response.redirect_to(admin_path(request, "/posts/#{id}?notice=saved"))
            else
              response.status = 422
              response.render(view, post:, form: form.merge(post_image.form_state(image)), errors: result.failure,
                                    languages: language_repo.all.select(&:enabled))
            end
          end
        end
      end
    end
  end
end
