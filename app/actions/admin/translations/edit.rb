# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Translations
        # Editor for one translation of a post: the newest version's fields,
        # publishing, preview link and version history. A missing
        # translation in an enabled language opens an empty form.
        class Edit < Crisantemo::AdminAction
          include Deps["repos.admin_post_repo", "repos.language_repo"]

          def handle(request, response)
            post = admin_post_repo.find(request.params[:id].to_i)
            language = language_repo.all.find { _1.code == request.params[:language] && _1.enabled }
            halt 404 unless post && language

            translation = post.translations[language.code]
            latest = translation&.latest
            response[:post] = post
            response[:language] = language
            response[:translation] = translation
            response[:form] = {
              title: latest&.title.to_s, image_alt: latest&.image_alt.to_s, abstract: latest&.abstract.to_s,
              lead: latest&.lead.to_s, body: latest&.body.to_s
            }
          end
        end
      end
    end
  end
end
