# frozen_string_literal: true

module Crisantemo
  module Repos
    # Languages the site can be read in, configured in the admin panel.
    class LanguageRepo < Crisantemo::DB::Repo
      # Used when no language is marked as the default (a database the
      # seeds haven't run on).
      FALLBACK_DEFAULT = "en"

      # A language. `code` is also its URL suffix (for example "pt-br").
      # `default` marks the site's default language: no URL suffix, the
      # language new content starts in and missing translations fall back to.
      Language = Data.define(:code, :name, :enabled, :position, :default) do
        def initialize(code:, name:, enabled:, position:, default: false) = super
      end

      # @return [Array<Language>] every language, enabled or not, in display order
      def all
        languages.order(:position, :code).to_a.map { |row|
          Language.new(code: row.code, name: row.name, enabled: row.enabled, position: row.position,
                       default: row.default)
        }
      end

      # @return [String] the default language's code
      def default_code = self.class.default_code(all)

      # The default among `languages`, so callers that already hold the
      # list (the URL middleware) needn't query again.
      #
      # @param languages [Array<Language>]
      # @return [String]
      def self.default_code(languages) = languages.find(&:default)&.code || FALLBACK_DEFAULT
    end
  end
end
