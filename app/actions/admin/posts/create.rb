# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Posts
        # Creates a post with its English draft.
        class Create < Crisantemo::AdminAction
          include Deps["content.post_editor", "repos.settings_repo", view: "views.admin.posts.new"]

          FIELDS = %i[slug published_at tags title abstract lead body].freeze

          def handle(request, response)
            form = FIELDS.to_h { [_1, request.params[_1].to_s] }
            published_at = Web::LocalTime.parse(form[:published_at], settings_repo.site.time_zone)

            result = post_editor.create(**form.except(:published_at), published_at:, user_id: current_user(response).id)
            if result.success?
              response.redirect_to(admin_path(request, "/posts/#{result.value!}?notice=created"))
            else
              response.status = 422
              response.render(view, form:, errors: result.failure)
            end
          end
        end
      end
    end
  end
end
