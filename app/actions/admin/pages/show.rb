# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Pages
        # A page's overview: slug, translations, delete or restore.
        class Show < Crisantemo::AdminAction
          include Deps["repos.admin_page_repo", "repos.language_repo"]

          def handle(request, response)
            page = admin_page_repo.find(request.params[:id].to_i)
            halt 404 unless page

            response[:page] = page
            response[:form] = {slug: page.slug}
            response[:languages] = language_repo.all.select(&:enabled)
            response[:error_statuses] = []
          end
        end
      end
    end
  end
end
