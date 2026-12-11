# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Links
        # Replaces the sidebar or footer links with the submitted rows.
        #
        # A row is a page (page_id) or an external URL with labels, as its
        # kind says; rows marked for removal or left empty are dropped; the
        # rest are ordered by their position field.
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
                                  # Filled rows first, as in Edit, so blank ones stay grouped
                                  # under "Add links" with their own numbering.
                                  rows: rows.map { to_row(_1) }.partition { !_1[:new] }.flatten(1),
                                  pages: page_repo.summaries(language: language_repo.default_code).values.sort_by(&:title),
                                  languages: language_repo.all.select(&:enabled))
          end

          private

          # Turns a submitted row back into an editor row, for re-rendering
          # the form after an error.
          #
          # @param row [Hash{String => Object}] submitted fields
          # @return [Hash] kind, page_id, url, labels and new (see Edit)
          def to_row(row)
            page_id = row["page_id"].to_s.empty? ? nil : row["page_id"].to_i
            url = row["url"].to_s
            labels = row["labels"] || {}
            # A row left empty is still a place for a new link, as in Edit.
            blank = page_id.nil? && url.strip.empty? && labels.values.all? { _1.to_s.strip.empty? }
            {kind: kind(row), page_id:, url:, labels:, new: blank}
          end

          # Which destination a submitted row uses. The form sends both a
          # page and a URL (the other one is only hidden), so the type
          # decides; rows without one (older forms, scripts) fall back to
          # "a page when one is chosen".
          #
          # @param row [Hash{String => Object}] submitted fields
          # @return ["page", "url"]
          def kind(row)
            return row["kind"] if %w[page url].include?(row["kind"])

            row["page_id"].to_s.empty? ? "url" : "page"
          end

          # @param row [Hash{String => Object}] a submitted row that is not blank
          # @return [Hash] a link for LinkRepo#replace
          # @raise [ArgumentError] when a page link has no page
          def to_link(row)
            if kind(row) == "url"
              {url: row["url"].to_s.strip, labels: row["labels"] || {}}
            elsif row["page_id"].to_s.empty?
              raise ArgumentError, "choose a page for each page link"
            else
              {page_id: row["page_id"].to_i}
            end
          end
        end
      end
    end
  end
end
