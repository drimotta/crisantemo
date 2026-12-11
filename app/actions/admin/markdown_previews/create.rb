# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module MarkdownPreviews
        # Renders the `markdown` param to an HTML fragment, for the body
        # editor's Preview tab (assets/js/admin/body_editor.js).
        #
        # It goes through Content::Markdown, the same pipeline as public
        # pages, so the preview shows what readers will see, sanitized the
        # same way. A POST (with the CSRF token) rather than a GET: bodies
        # can be longer than a URL allows.
        class Create < Crisantemo::AdminAction
          include Deps["content.markdown"]

          def handle(request, response)
            response.format = :html
            response.body = markdown.call(request.params[:markdown].to_s)
          end
        end
      end
    end
  end
end
