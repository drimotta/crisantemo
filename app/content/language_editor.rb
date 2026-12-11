# frozen_string_literal: true

require "dry/monads"

module Crisantemo
  module Content
    # Enables, disables, orders and adds languages.
    #
    # English is the default and always stays enabled. A new language's
    # code becomes a URL suffix, so it must look like a language tag and
    # must not clash with an existing slug.
    class LanguageEditor
      include Dry::Monads[:result]
      include Deps["relations.languages"]

      CODE = /\A[a-z]{2,3}(?:-[a-z0-9]{2,8})?\z/
      MAX_NAME = 50

      # @param states [Hash{String => Hash}] code => {enabled: Boolean, position: Integer}
      # @return [Success(true)]
      def update(states)
        db.transaction do
          states.each do |code, state|
            enabled = code == Web::LanguageSuffix::DEFAULT || state[:enabled]
            db[:languages].where(code:).update(enabled:, position: state[:position].to_i)
          end
        end
        Success(true)
      end

      # @return [Success(String), Failure(Hash)] the new code
      def add(code:, name:)
        code = code.to_s.strip
        name = name.to_s.strip
        errors = {}
        if !CODE.match?(code)
          errors[:code] = ["must be a language code like it or pt-br"]
        elsif db[:languages].where(code:).count.positive?
          errors[:code] = ["already exists"]
        elsif db[:slugs].where(slug: code).count.positive?
          errors[:code] = ["is already a post or page slug"]
        end
        errors[:name] = ["must be filled"] if name.empty?
        errors[:name] = ["must be at most #{MAX_NAME} characters"] if name.length > MAX_NAME
        return Failure(errors) unless errors.empty?

        position = (db[:languages].max(:position) || 0) + 1
        db[:languages].insert(code:, name:, enabled: false, position:)
        Success(code)
      end

      private

      def db = languages.dataset.db
    end
  end
end
