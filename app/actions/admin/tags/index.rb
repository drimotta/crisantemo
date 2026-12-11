# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Tags
        # Lists tags with their names and post counts.
        class Index < Crisantemo::AdminAction
          include Deps["repos.tag_repo"]

          def handle(_request, response)
            response[:tags] = tag_repo.all
          end
        end
      end
    end
  end
end
