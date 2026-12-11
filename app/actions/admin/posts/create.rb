# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Posts
        # Creates a post with its first draft, in the chosen language, and its
        # uploaded image.
        class Create < Crisantemo::AdminAction
          include Deps["content.post_editor", "content.post_image", "repos.settings_repo",
                       view: "views.admin.posts.new"]

          FIELDS = %i[slug published_at tags language title image_alt abstract lead body].freeze

          def handle(request, response)
            form = FIELDS.to_h { [_1, request.params[_1].to_s] }
            published_at = Web::LocalTime.parse(form[:published_at], settings_repo.site.time_zone)
            image = post_image.from_form(nil, upload: request.params[:image], cached: request.params[:image_cache])

            result = post_editor.create(**form.except(:published_at), published_at:, image:,
                                                                      user_id: current_user(response).id)
            if result.success?
              response.redirect_to(admin_path(request, "/posts/#{result.value!}?notice=created"))
            else
              response.status = 422
              response.render(view, form: form.merge(post_image.form_state(image)), errors: result.failure)
            end
          end
        end
      end
    end
  end
end
