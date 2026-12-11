# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Tags
        # Rename form, and the merge form, for one tag.
        class Edit < Crisantemo::AdminAction
          include Deps["repos.tag_repo", "repos.language_repo"]

          def handle(request, response)
            tag = tag_repo.find(request.params[:id].to_i)
            halt 404 unless tag

            response[:tag] = tag
            response[:form] = {names: tag.names}
            response[:others] = tag_repo.all.reject { _1.id == tag.id }
            response[:languages] = language_repo.all.select(&:enabled)
          end
        end
      end
    end
  end
end
