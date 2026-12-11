# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Pages
        # Changes a page's slug.
        class Update < Crisantemo::AdminAction
          include Deps["content.page_editor", "repos.admin_page_repo", "repos.language_repo",
                       view: "views.admin.pages.show"]

          def handle(request, response)
            page = admin_page_repo.find(request.params[:id].to_i)
            halt 404 unless page

            form = {slug: request.params[:slug].to_s}
            result = page_editor.update(page.id, slug: form[:slug])
            if result.success?
              response.redirect_to(admin_path(request, "/pages/#{page.id}?notice=saved"))
            else
              response.status = 422
              response.render(view, page:, form:, errors: result.failure, error_statuses: [],
                                    languages: language_repo.all.select(&:enabled))
            end
          end
        end
      end
    end
  end
end
