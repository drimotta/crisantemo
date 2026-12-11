# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Posts
        # Form for a new post: slug, date, tags and the draft in the default language.
        class New < Crisantemo::AdminAction
          include Deps["repos.settings_repo", "clock"]

          def handle(_request, response)
            response[:form] = {
              slug: "", tags: "", title: "", image_alt: "", abstract: "", lead: "", body: "",
              published_at: Web::LocalTime.input(clock.call, settings_repo.site.time_zone)
            }
          end
        end
      end
    end
  end
end
