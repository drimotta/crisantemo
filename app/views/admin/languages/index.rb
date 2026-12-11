# frozen_string_literal: true

module Crisantemo
  module Views
    module Admin
      module Languages
        # The languages list and the add-language form.
        class Index < Crisantemo::AdminView
          expose :languages, decorate: false
          expose :new_language, decorate: false
          # When renaming failed: the names as saved (code => name, for the
          # labels while `languages` holds the typed ones), each failing
          # code's messages, and those messages keyed for the error summary.
          expose :saved_names, decorate: false, default: {}
          expose :name_errors, decorate: false, default: {}
          expose :update_errors, decorate: false, default: nil

          expose :page_title, layout: true do
            "Languages"
          end
        end
      end
    end
  end
end
