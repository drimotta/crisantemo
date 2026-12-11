# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Dashboard
        # The admin home: content counts, recent posts and quick actions.
        class Show < Crisantemo::AdminAction
          include Deps["repos.admin_stats_repo", "repos.admin_post_repo", "clock"]

          # Posts listed under "Recent posts".
          RECENT = 5

          def handle(_request, response)
            now = clock.call
            response[:stats] = admin_stats_repo.counts(now:)
            response[:recent_posts] = admin_post_repo.list.reject(&:deleted_at).first(RECENT)
            response[:now] = now
          end
        end
      end
    end
  end
end
