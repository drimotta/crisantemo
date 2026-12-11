# frozen_string_literal: true

module Crisantemo
  module Views
    module Admin
      module Versions
        # One version, read-only.
        class Show < Crisantemo::AdminView
          include Deps["content.markdown", "repos.settings_repo"]

          expose :version, decorate: false

          expose :body_html do |version|
            markdown.call(version.body).html_safe
          end

          expose :saved_at do |version|
            Web::LocalTime.input(version.created_at, settings_repo.site.time_zone).tr("T", " ")
          end

          expose :page_title, layout: true do |version|
            "Version #{version.id}"
          end
        end
      end
    end
  end
end
