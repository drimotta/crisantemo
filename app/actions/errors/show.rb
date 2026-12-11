# frozen_string_literal: true

module Crisantemo
  module Actions
    module Errors
      # Renders an error page for Web::ErrorPages: the static page chosen
      # for the status in the settings, or a default localized message.
      #
      # Only reachable through the middleware, which sets the status in the
      # Rack env; a direct request is an ordinary 404.
      class Show < Crisantemo::Action
        include Deps["repos.page_repo", "repos.settings_repo"]

        def handle(request, response)
          status = request.env[Web::ErrorPages::STATUS_KEY]
          halt 404 unless Web::ErrorPages::HANDLED.include?(status)

          page_id = settings_repo.site.error_page_ids[status]
          response[:page] = page_id && page_repo.find_public_by_id(id: page_id, language: language(request))
          response[:status_code] = status
          response.status = status
          response.headers[Web::ErrorPages::MARKER] = "1"
        end
      end
    end
  end
end
