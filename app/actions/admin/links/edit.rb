# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Links
        # Editor for the sidebar or footer links, with a few blank rows for
        # new links.
        class Edit < Crisantemo::AdminAction
          include Deps["repos.link_repo", "repos.page_repo", "repos.language_repo"]

          # Blank rows offered for new links.
          BLANK_ROWS = 3

          def handle(request, response)
            area = request.params[:area].to_s
            halt 404 unless Repos::LinkRepo::AREAS.include?(area)

            rows = link_repo.editable(area).map { {page_id: _1.page_id, url: _1.url.to_s, labels: _1.labels} }
            response[:area] = area
            response[:rows] = rows + Array.new(BLANK_ROWS) { {page_id: nil, url: "", labels: {}} }
            response[:pages] = page_repo.summaries(language: language_repo.default_code).values.sort_by(&:title)
            response[:languages] = language_repo.all.select(&:enabled)
          end
        end
      end
    end
  end
end
