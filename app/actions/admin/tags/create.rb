# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Tags
        # Creates a tag.
        class Create < Crisantemo::AdminAction
          include Deps["content.tag_editor", "repos.language_repo", view: "views.admin.tags.new"]

          def handle(request, response)
            form = {slug: request.params[:slug].to_s, names: names_param(request)}
            result = tag_editor.create(**form)

            if result.success?
              response.redirect_to(admin_path(request, "/tags?notice=created"))
            else
              response.status = 422
              response.render(view, form:, errors: result.failure, languages: language_repo.all.select(&:enabled))
            end
          end

          private

          def names_param(request)
            names = request.params[:names]
            names.respond_to?(:to_h) ? names.to_h.to_h { [_1.to_s, _2.to_s] } : {}
          end
        end
      end
    end
  end
end
