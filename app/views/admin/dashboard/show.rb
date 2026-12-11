# frozen_string_literal: true

module Crisantemo
  module Views
    module Admin
      module Dashboard
        # The admin home.
        class Show < Crisantemo::AdminView
          include Deps["repos.settings_repo"]

          expose :stats, decorate: false
          expose :recent_posts, decorate: false
          expose :now, decorate: false

          # Stat tiles: [label, value, icon, link path under /admin].
          expose :tiles, decorate: false do |stats|
            [
              ["Published", stats.published, "published", "/posts"],
              ["Drafts", stats.drafts, "draft", "/posts"],
              ["Scheduled", stats.scheduled, "scheduled", "/posts"],
              ["Pages", stats.pages, "pages", "/pages"],
              ["Tags", stats.tags, "tags", "/tags"],
              ["Users", stats.users, "users", "/users"]
            ]
          end

          expose :format_time, decorate: false do
            zone = settings_repo.site.time_zone
            ->(time) { Web::LocalTime.input(time, zone).tr("T", " ") }
          end

          expose :page_title, layout: true do
            "Dashboard"
          end
        end
      end
    end
  end
end
