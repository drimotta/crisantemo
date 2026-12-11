# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Versions
        # One old version, read-only, with a button to restore it.
        class Show < Crisantemo::AdminAction
          include Deps["repos.admin_post_repo"]

          def handle(request, response)
            version = admin_post_repo.version(request.params[:id].to_i)
            halt 404 unless version

            response[:version] = version
          end
        end
      end
    end
  end
end
