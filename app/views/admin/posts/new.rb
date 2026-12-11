# frozen_string_literal: true

module Crisantemo
  module Views
    module Admin
      module Posts
        # Form for a new post.
        class New < Crisantemo::AdminView
          include Deps["repos.settings_repo"]

          expose :form, decorate: false

          expose :time_zone do
            settings_repo.site.time_zone
          end

          expose :page_title, layout: true do
            "New post"
          end
        end
      end
    end
  end
end
