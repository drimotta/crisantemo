# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Tags
        # Renames a tag in its languages.
        class Update < Crisantemo::AdminAction
          include Deps["content.tag_editor", "repos.tag_repo", "repos.language_repo", view: "views.admin.tags.edit"]

          def handle(request, response)
            tag = tag_repo.find(request.params[:id].to_i)
            halt 404 unless tag

            names = request.params[:names].respond_to?(:to_h) ? request.params[:names].to_h.to_h { [_1.to_s, _2.to_s] } : {}
            result = tag_editor.rename(tag.id, names:)

            if result.success?
              response.redirect_to(admin_path(request, "/tags?notice=saved"))
            else
              response.status = 422
              response.render(view, tag:, form: {names:}, errors: result.failure,
                                    others: tag_repo.all.reject { _1.id == tag.id },
                                    languages: language_repo.all.select(&:enabled))
            end
          end
        end
      end
    end
  end
end
