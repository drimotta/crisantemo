# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Posts
        # A post's overview: slug, date and tags form; translations and
        # their states; delete or restore.
        class Show < Crisantemo::AdminAction
          include Deps["repos.admin_post_repo", "repos.settings_repo", "repos.language_repo"]

          def handle(request, response)
            post = admin_post_repo.find(request.params[:id].to_i)
            halt 404 unless post

            response[:post] = post
            response[:languages] = language_repo.all.select(&:enabled)
            response[:form] = {
              slug: post.slug, tags: post.tags.join(", "),
              published_at: Web::LocalTime.input(post.published_at, settings_repo.site.time_zone)
            }
          end
        end
      end
    end
  end
end
