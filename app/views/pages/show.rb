# frozen_string_literal: true

module Crisantemo
  module Views
    module Pages
      # Renders a static page: title, lead and body; no date or tags.
      class Show < Crisantemo::Views::ContentView
        expose :page, decorate: false

        expose :document, decorate: false do |page|
          page
        end
      end
    end
  end
end
