# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Translations
        # Saves a translation as a new draft version.
        class Save < Crisantemo::AdminAction
          include Deps["content.post_editor", "repos.admin_post_repo", "repos.language_repo",
                       view: "views.admin.translations.edit"]

          def handle(request, response)
            id = request.params[:id].to_i
            code = request.params[:language].to_s
            form = %i[title image_alt abstract lead body].to_h { [_1, request.params[_1].to_s] }

            result = post_editor.save_translation(id, language: code, user_id: current_user(response).id, **form)
            if result.success?
              response.redirect_to(admin_path(request, "/posts/#{id}/#{code}?notice=saved"))
            else
              post = admin_post_repo.find(id)
              language = language_repo.all.find { _1.code == code && _1.enabled }
              halt 404 unless post && language

              response.status = 422
              response.render(view, post:, language:, translation: post.translations[code], form:,
                                    errors: result.failure)
            end
          end
        end
      end
    end
  end
end
