# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Links
        # Editor for the sidebar or footer links, with a few blank rows for
        # new links.
        #
        # Each row is a Hash of kind ("page" or "url", which destination the
        # row uses), page_id, url, labels and new; `new` marks the
        # blank rows so the template can tell them apart from saved links
        # (shown alike, they looked like empty links added by every save).
        class Edit < Crisantemo::AdminAction
          include Deps["repos.link_repo", "repos.page_repo", "repos.language_repo"]

          # Blank rows offered for new links.
          BLANK_ROWS = 3

          def handle(request, response)
            area = request.params[:area].to_s
            halt 404 unless Repos::LinkRepo::AREAS.include?(area)

            rows = link_repo.editable(area).map {
              {kind: _1.page_id ? "page" : "url", page_id: _1.page_id, url: _1.url.to_s, labels: _1.labels, new: false}
            }
            response[:area] = area
            response[:rows] = rows + Array.new(BLANK_ROWS) { {kind: "url", page_id: nil, url: "", labels: {}, new: true} }
            response[:pages] = page_repo.summaries(language: language_repo.default_code).values.sort_by(&:title)
            response[:languages] = language_repo.all.select(&:enabled)
          end
        end
      end
    end
  end
end
