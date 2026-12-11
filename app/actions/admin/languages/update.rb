# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Languages
        # Saves which languages are enabled and their order.
        class Update < Crisantemo::AdminAction
          include Deps["content.language_editor", "repos.language_repo"]

          def handle(request, response)
            submitted = Crisantemo::Admin::Params.hash(request.params[:languages])
            states = language_repo.all.to_h { |language|
              row = submitted.fetch(language.code, {})
              [language.code, {enabled: Crisantemo::Admin::Params.checked?(row["enabled"]),
                               position: row.fetch("position", language.position)}]
            }

            language_editor.update(states)
            response.redirect_to(admin_path(request, "/settings/languages?notice=saved"))
          end
        end
      end
    end
  end
end
