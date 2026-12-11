# frozen_string_literal: true

module Crisantemo
  module Views
    module Admin
      module Posts
        # A post's overview.
        class Show < Crisantemo::AdminView
          include Deps["repos.settings_repo"]

          expose :post, decorate: false
          expose :form, decorate: false
          expose :languages, decorate: false

          expose :time_zone do
            settings_repo.site.time_zone
          end

          expose :page_title, layout: true do |post|
            "Post: #{post.slug}"
          end
        end
      end
    end
  end
end
