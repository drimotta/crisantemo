# frozen_string_literal: true

module Crisantemo
  module Repos
    # Languages the site can be read in, configured in the admin panel.
    class LanguageRepo < Crisantemo::DB::Repo
      # A language. `code` is also its URL suffix (for example "pt-br").
      Language = Data.define(:code, :name, :enabled, :position)

      # @return [Array<Language>] every language, enabled or not, in display order
      def all
        languages.order(:position, :code).to_a.map { |row|
          Language.new(code: row.code, name: row.name, enabled: row.enabled, position: row.position)
        }
      end
    end
  end
end
