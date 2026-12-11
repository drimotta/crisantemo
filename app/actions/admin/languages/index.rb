# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Languages
        # Languages: enable, disable, order, and add.
        class Index < Crisantemo::AdminAction
          include Deps["repos.language_repo"]

          def handle(_request, response)
            response[:languages] = language_repo.all
            response[:new_language] = {code: "", name: ""}
          end
        end
      end
    end
  end
end
