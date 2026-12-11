# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Tags
        # Form for a new tag.
        class New < Crisantemo::AdminAction
          include Deps["repos.language_repo"]

          def handle(_request, response)
            response[:form] = {slug: "", names: {}}
            response[:languages] = language_repo.all.select(&:enabled)
          end
        end
      end
    end
  end
end
