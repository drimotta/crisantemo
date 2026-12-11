# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module PageTranslations
        # Editor for one translation of a static page.
        class Edit < Crisantemo::AdminAction
          include Deps["repos.admin_page_repo", "repos.language_repo"]

          def handle(request, response)
            page = admin_page_repo.find(request.params[:id].to_i)
            language = language_repo.all.find { _1.code == request.params[:language] && _1.enabled }
            halt 404 unless page && language

            translation = page.translations[language.code]
            response[:page] = page
            response[:language] = language
            response[:form] = {title: translation&.title.to_s, lead: translation&.lead.to_s,
                               body: translation&.body.to_s}
          end
        end
      end
    end
  end
end
