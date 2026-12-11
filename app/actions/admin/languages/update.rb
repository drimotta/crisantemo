# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Languages
        # Saves which languages are enabled, their order and the default.
        class Update < Crisantemo::AdminAction
          include Deps["content.language_editor", "repos.language_repo"]

          def handle(request, response)
            submitted = Crisantemo::Admin::Params.hash(request.params[:languages])
            states = language_repo.all.to_h { |language|
              row = submitted.fetch(language.code, {})
              # The current default shows no checkbox ("always"): it stays
              # enabled even when another language becomes the default.
              enabled = language.default || Crisantemo::Admin::Params.checked?(row["enabled"])
              [language.code, {enabled:,
                               position: row.fetch("position", language.position)}]
            }

            language_editor.update(states, default: request.params[:default_language]&.to_s)
            response.redirect_to(admin_path(request, "/settings/languages?notice=saved"))
          end
        end
      end
    end
  end
end
