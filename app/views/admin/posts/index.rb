# frozen_string_literal: true

module Crisantemo
  module Views
    module Admin
      module Posts
        # Lists posts.
        class Index < Crisantemo::AdminView
          include Deps["repos.settings_repo"]

          expose :posts, decorate: false
          expose :deleted_posts, decorate: false
          expose :now, decorate: false

          # Formats a UTC time in the site time zone, for tables.
          expose :format_time, decorate: false do
            zone = settings_repo.site.time_zone
            ->(time) { Web::LocalTime.input(time, zone).tr("T", " ") }
          end

          expose :page_title, layout: true do
            "Posts"
          end
        end
      end
    end
  end
end
