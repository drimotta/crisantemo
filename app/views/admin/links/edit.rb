# frozen_string_literal: true

module Crisantemo
  module Views
    module Admin
      module Links
        # Editor for the sidebar or footer links.
        class Edit < Crisantemo::AdminView
          expose :area
          expose :rows, decorate: false
          expose :pages, decorate: false
          expose :languages, decorate: false

          # What each row is called when a move is announced ("About moved to
          # position 1 of 3."): the page's title, else the label in the first
          # enabled language that has one, else the URL.
          #
          # @return [Array<String, nil>] one name per row, by index; nil for
          #   rows with nothing to go by (blank rows for new links)
          expose :row_names, decorate: false do |rows, pages, languages|
            titles = pages.to_h { [_1.id, _1.title] }
            rows.map do |row|
              label = languages.map { row[:labels][_1.code].to_s.strip }.find { !_1.empty? }
              [titles[row[:page_id]], label, row[:url].to_s.strip].find { !_1.to_s.empty? }
            end
          end

          expose :page_title, layout: true do |area|
            "#{area.capitalize} links"
          end
        end
      end
    end
  end
end
