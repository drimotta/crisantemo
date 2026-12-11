# auto_register: false
# frozen_string_literal: true

module Crisantemo
  module Content
    # Picks which translation to show when the requested one may be
    # missing: the requested language, then the site's default language,
    # then the original (the first translation written).
    #
    # The last step keeps content readable after the default language
    # changes: a post written only in English still shows when Portuguese
    # becomes the default.
    module LanguageFallback
      module_function

      # @param rows [Array<Hash>] one per translation
      # @param requested [String] the requested language code
      # @param default [String] the default language code
      # @param language [Symbol] the key holding a row's language code
      # @param order [Symbol] the key ordering rows by age (lowest is the original)
      # @return [Hash, nil] the row to show; nil when `rows` is empty
      def pick(rows, requested:, default:, language: :language_code, order: :translation_id)
        rows.find { _1[language] == requested } ||
          rows.find { _1[language] == default } ||
          rows.min_by { _1[order] }
      end
    end
  end
end
