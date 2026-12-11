# frozen_string_literal: true

module Crisantemo
  module Views
    module Admin
      module Tags
        # Lists tags.
        class Index < Crisantemo::AdminView
          expose :tags, decorate: false

          expose :page_title, layout: true do
            "Tags"
          end
        end
      end
    end
  end
end
