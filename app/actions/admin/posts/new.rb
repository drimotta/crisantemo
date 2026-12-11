# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Posts
        # Form for a new post: slug, date, tags, image and the first draft,
        # in the default language unless another is chosen.
        class New < Crisantemo::AdminAction
          include Deps["repos.settings_repo", "repos.language_repo", "clock"]

          def handle(_request, response)
            response[:form] = {
              slug: "", tags: "", language: language_repo.default_code,
              title: "", image_alt: "", abstract: "", lead: "", body: "",
              published_at: Web::LocalTime.input(clock.call, settings_repo.site.time_zone)
            }
          end
        end
      end
    end
  end
end
