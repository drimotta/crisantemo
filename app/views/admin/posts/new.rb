# frozen_string_literal: true

module Crisantemo
  module Views
    module Admin
      module Posts
        # Form for a new post.
        class New < Crisantemo::AdminView
          include Deps["repos.settings_repo", "repos.language_repo"]

          expose :form, decorate: false

          # Languages the first draft can be written in.
          expose :languages, decorate: false do
            language_repo.all.select(&:enabled)
          end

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
