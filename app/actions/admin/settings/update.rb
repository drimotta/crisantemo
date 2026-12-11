# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Settings
        # Saves the site settings form.
        class Update < Crisantemo::AdminAction
          include Deps["content.settings_editor", view: "views.admin.settings.show"]

          def handle(request, response)
            params = request.params
            sidebar = Crisantemo::Admin::Params.hash(params[:sidebar])
            components = Repos::SettingsRepo::SIDEBAR_COMPONENTS
              .map { |key| {key:, visible: Crisantemo::Admin::Params.checked?(sidebar.dig(key, "visible")),
                            position: sidebar.dig(key, "position").to_i} }
              .sort_by { [_1[:position], Repos::SettingsRepo::SIDEBAR_COMPONENTS.index(_1[:key])] }
              .map { _1.except(:position) }

            form = {
              title: Crisantemo::Admin::Params.hash(params[:title]),
              description: Crisantemo::Admin::Params.hash(params[:description]),
              time_zone: params[:time_zone].to_s, favicon_url: params[:favicon_url].to_s.strip,
              copyright_holder: params[:copyright_holder].to_s, license: params[:license].to_s,
              image_hosts: params[:image_hosts].to_s.split(/\s+/).reject(&:empty?),
              error_page_ids: {404 => params[:error_page_404], 500 => params[:error_page_500]}
                .reject { _2.to_s.empty? }.transform_values(&:to_i),
              sidebar_components: components
            }

            result = settings_editor.call(form)
            if result.success?
              response.redirect_to(admin_path(request, "/settings?notice=saved"))
            else
              response.status = 422
              response.render(view, form: form.merge(image_hosts: form[:image_hosts].join("\n")),
                                    errors: result.failure)
            end
          end
        end
      end
    end
  end
end
