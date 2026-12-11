# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module PageTranslations
        # Saves (and so publishes) a page translation.
        class Save < Crisantemo::AdminAction
          include Deps["content.page_editor", "repos.admin_page_repo", "repos.language_repo",
                       view: "views.admin.page_translations.edit"]

          def handle(request, response)
            id = request.params[:id].to_i
            code = request.params[:language].to_s
            form = %i[title lead body].to_h { [_1, request.params[_1].to_s] }

            result = page_editor.save_translation(id, language: code, **form)
            if result.success?
              response.redirect_to(admin_path(request, "/pages/#{id}/#{code}?notice=saved"))
            else
              page = admin_page_repo.find(id)
              language = language_repo.all.find { _1.code == code && _1.enabled }
              halt 404 unless page && language

              response.status = 422
              response.render(view, page:, language:, form:, errors: result.failure)
            end
          end
        end
      end
    end
  end
end
