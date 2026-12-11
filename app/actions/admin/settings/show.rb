# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Settings
        # The site settings form.
        class Show < Crisantemo::AdminAction
          include Deps["repos.settings_repo"]

          def handle(_request, response)
            site = settings_repo.site
            response[:form] = {
              title: site.titles, description: site.descriptions, time_zone: site.time_zone,
              favicon_url: site.favicon_url.to_s, copyright_holder: site.copyright_holder,
              license: site.license, image_hosts: site.image_hosts.join("\n"),
              error_page_ids: site.error_page_ids,
              sidebar_components: site.sidebar_components.map { {key: _1.key, visible: _1.visible} }
            }
          end
        end
      end
    end
  end
end
