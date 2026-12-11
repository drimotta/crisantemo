# frozen_string_literal: true

require "json"

module Crisantemo
  module Actions
    module Admin
      module Tags
        # Existing tag slugs matching `q`, as a JSON array of strings, for
        # the post editor's tag field (assets/js/admin/tag_picker.js).
        # Signed-in admins only, like every admin action.
        #
        # @example
        #   GET /admin/tags/suggestions?q=rub  # => ["ruby","ruby-on-rails"]
        class Suggestions < Crisantemo::AdminAction
          include Deps["repos.tag_repo"]

          def handle(request, response)
            response.format = :json
            response.body = JSON.generate(tag_repo.search(request.params[:q].to_s))
          end
        end
      end
    end
  end
end
