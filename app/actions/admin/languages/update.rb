# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Languages
        # Saves the languages' names, which are enabled, their order and the
        # default. A bad name saves nothing and shows the list again, as typed.
        class Update < Crisantemo::AdminAction
          include Deps["content.language_editor", "repos.language_repo",
                       view: "views.admin.languages.index"]

          def handle(request, response)
            submitted = Crisantemo::Admin::Params.hash(request.params[:languages])
            languages = language_repo.all
            states = languages.to_h { |language|
              row = submitted.fetch(language.code, {})
              # The current default shows no checkbox ("always"): it stays
              # enabled even when another language becomes the default.
              enabled = language.default || Crisantemo::Admin::Params.checked?(row["enabled"])
              state = {enabled:, position: row.fetch("position", language.position)}
              state[:name] = row["name"].to_s if row.key?("name")
              [language.code, state]
            }

            result = language_editor.update(states, default: request.params[:default_language]&.to_s)
            if result.success?
              response.redirect_to(admin_path(request, "/settings/languages?notice=saved"))
            else
              render_name_errors(response, languages, states, result.failure)
            end
          end

          private

          # Re-renders the list with the submitted names, so nothing typed is
          # lost, and the errors named after each language's saved name.
          def render_name_errors(response, languages, states, name_errors)
            typed = languages.map { |language| language.with(name: states[language.code].fetch(:name, language.name)) }
            saved_names = languages.to_h { [_1.code, _1.name] }
            response.status = 422
            response.render(view, languages: typed, saved_names:, name_errors:,
                                  update_errors: name_errors.transform_keys { "Name of #{saved_names[_1]}" },
                                  new_language: {code: "", name: ""})
          end
        end
      end
    end
  end
end
