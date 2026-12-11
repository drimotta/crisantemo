# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Pages
        # Lists static pages.
        class Index < Crisantemo::AdminAction
          include Deps["repos.admin_page_repo"]

          def handle(_request, response)
            response[:pages] = admin_page_repo.all
          end
        end
      end
    end
  end
end
