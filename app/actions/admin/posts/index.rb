# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Posts
        # Lists every post, with deleted ones in their own section.
        class Index < Crisantemo::AdminAction
          include Deps["repos.admin_post_repo", "clock"]

          def handle(_request, response)
            rows = admin_post_repo.list
            response[:posts] = rows.reject(&:deleted_at)
            response[:deleted_posts] = rows.select(&:deleted_at)
            response[:now] = clock.call
          end
        end
      end
    end
  end
end
