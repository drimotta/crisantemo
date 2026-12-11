# frozen_string_literal: true

module Crisantemo
  module Views
    module Errors
      # An error page: the configured static page, or a default message.
      class Show < Crisantemo::View
        include Deps["content.markdown"]

        # The static page chosen for this status, or nil.
        expose :page, decorate: false
        expose :status_code, decorate: false

        expose :body_html do |page|
          markdown.call(page.body).html_safe if page
        end

        expose :page_title, layout: true do |page, status_code, context:|
          page ? page.title : context.i18n.translate("errors.#{status_code}.title")
        end
      end
    end
  end
end
