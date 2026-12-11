# frozen_string_literal: true

require "tzinfo"

module Crisantemo
  module Views
    module Admin
      module Settings
        # The site settings form.
        class Show < Crisantemo::AdminView
          include Deps["repos.language_repo", "repos.page_repo"]

          expose :form, decorate: false

          expose :languages, decorate: false do
            language_repo.all.select(&:enabled)
          end

          # Pages that can be chosen as error pages, by title.
          expose :pages, decorate: false do
            page_repo.summaries(language: language_repo.default_code).values.sort_by(&:title)
          end

          expose :time_zones, decorate: false do
            TZInfo::Timezone.all_identifiers.sort
          end

          expose :page_title, layout: true do
            "Settings"
          end
        end
      end
    end
  end
end
