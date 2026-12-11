# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Languages
        # Adds a language (disabled until enabled in the list).
        class Create < Crisantemo::AdminAction
          include Deps["content.language_editor", "repos.language_repo", view: "views.admin.languages.index"]

          def handle(request, response)
            new_language = {code: request.params[:code].to_s, name: request.params[:name].to_s}
            result = language_editor.add(**new_language)

            if result.success?
              response.redirect_to(admin_path(request, "/settings/languages?notice=created"))
            else
              response.status = 422
              response.render(view, languages: language_repo.all, new_language:, errors: result.failure)
            end
          end
        end
      end
    end
  end
end
