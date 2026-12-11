# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Links
        # Replaces the sidebar or footer links with the submitted rows.
        #
        # A row is a page (page_id) or an external URL with labels; rows
        # marked for removal or left empty are dropped; the rest are ordered
        # by their position field.
        class Update < Crisantemo::AdminAction
          include Deps["repos.link_repo", "repos.page_repo", "repos.language_repo", view: "views.admin.links.edit"]

          def handle(request, response)
            area = request.params[:area].to_s
            halt 404 unless Repos::LinkRepo::AREAS.include?(area)

            submitted = Crisantemo::Admin::Params.hash(request.params[:links])
            rows = submitted.sort_by { |index, _| index.to_i }.map(&:last)
            links = rows
              .reject { Crisantemo::Admin::Params.checked?(_1["remove"]) }
              .reject { _1["page_id"].to_s.empty? && _1["url"].to_s.strip.empty? }
              .each_with_index.sort_by { |row, index| [row["position"].to_s.empty? ? 1_000 : row["position"].to_i, index] }
              .map { |row, _| to_link(row) }

            link_repo.replace(area:, links:)
            response.redirect_to(admin_path(request, "/settings/links/#{area}?notice=saved"))
          rescue ArgumentError => error
            response.status = 422
            response.render(view, area:, errors: {links: [error.message]},
                                  rows: rows.map { {page_id: _1["page_id"].to_s.empty? ? nil : _1["page_id"].to_i,
                                                    url: _1["url"].to_s, labels: _1["labels"] || {}} },
                                  pages: page_repo.summaries(language: language_repo.default_code).values.sort_by(&:title),
                                  languages: language_repo.all.select(&:enabled))
          end

          private

          def to_link(row)
            if row["page_id"].to_s.empty?
              {url: row["url"].to_s.strip, labels: row["labels"] || {}}
            else
              {page_id: row["page_id"].to_i}
            end
          end
        end
      end
    end
  end
end
