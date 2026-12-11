# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Pages
        # Soft-deletes a page. When the page is configured as an error page,
        # the first request only shows a warning with a confirm button.
        class Delete < Crisantemo::AdminAction
          include Deps["content.page_editor", "repos.admin_page_repo", "repos.settings_repo",
                       "repos.language_repo", view: "views.admin.pages.show"]

          def handle(request, response)
            page = admin_page_repo.find(request.params[:id].to_i)
            halt 404 unless page

            statuses = settings_repo.site.error_page_ids.select { |_status, id| id == page.id }.keys.sort
            if statuses.any? && request.params[:confirm] != "1"
              response.status = 409
              return response.render(view, page:, form: {slug: page.slug}, error_statuses: statuses,
                                           languages: language_repo.all.select(&:enabled))
            end

            page_editor.delete(page.id)
            response.redirect_to(admin_path(request, "/pages/#{page.id}?notice=deleted"))
          end
        end
      end
    end
  end
end
