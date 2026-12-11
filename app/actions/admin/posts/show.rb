# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Posts
        # A post's edit page: the new post form (without the language
        # choice) filled with the post's details and its main translation's
        # newest text (see AdminPostRepo::Detail#main_language); below it,
        # publishing, the other translations and delete or restore.
        class Show < Crisantemo::AdminAction
          include Deps["repos.admin_post_repo", "repos.settings_repo", "repos.language_repo"]

          def handle(request, response)
            post = admin_post_repo.find(request.params[:id].to_i)
            halt 404 unless post

            latest = post.translations[post.main_language(language_repo.default_code)]&.latest
            response[:post] = post
            response[:languages] = language_repo.all.select(&:enabled)
            response[:form] = {
              slug: post.slug, tags: post.tags.join(", "),
              published_at: Web::LocalTime.input(post.published_at, settings_repo.site.time_zone),
              title: latest&.title.to_s, image_alt: latest&.image_alt.to_s, abstract: latest&.abstract.to_s,
              lead: latest&.lead.to_s, body: latest&.body.to_s
            }
          end
        end
      end
    end
  end
end
