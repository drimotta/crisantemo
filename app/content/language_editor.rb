# frozen_string_literal: true

require "dry/monads"

module Crisantemo
  module Content
    # Enables, disables, orders, renames and adds languages, and chooses
    # the default.
    #
    # Exactly one language is the default, and it always stays enabled. A
    # new language's
    # code becomes a URL suffix, so it must look like a language tag and
    # must not clash with an existing slug.
    class LanguageEditor
      include Dry::Monads[:result]
      include Deps["relations.languages"]

      CODE = /\A[a-z]{2,3}(?:-[a-z0-9]{2,8})?\z/
      MAX_NAME = 50

      # @param states [Hash{String => Hash}] code => {enabled: Boolean,
      #   position: Integer, name: String (optional; leaving it out keeps
      #   the name)}
      # @param default [String, nil] the new default language's code; nil
      #   or an unknown code keeps the current one. Choosing a disabled
      #   language enables it.
      # @return [Success(true), Failure(Hash{String => Array<String>})]
      #   messages for each code whose name is invalid; then nothing is saved
      def update(states, default: nil)
        names = states.filter_map { |code, state| [code, state[:name].to_s.strip] if state.key?(:name) }.to_h
        errors = names.filter_map { |code, name| [code, name_errors(name)] if name_errors(name) }.to_h
        return Failure(errors) unless errors.empty?

        db.transaction do
          if default && db[:languages].where(code: default).count.positive?
            db[:languages].update(default: Sequel.expr(:code) =~ default)
          end
          default_code = db[:languages].where(default: true).get(:code)
          states.each do |code, state|
            enabled = code == default_code || state[:enabled]
            row = {enabled:, position: state[:position].to_i}
            row[:name] = names[code] if names.key?(code)
            db[:languages].where(code:).update(row)
          end
          db[:languages].where(default: true).update(enabled: true)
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
        errors[:name] = name_errors(name) if name_errors(name)
        return Failure(errors) unless errors.empty?

        position = (db[:languages].max(:position) || 0) + 1
        db[:languages].insert(code:, name:, enabled: false, position:)
        Success(code)
      end

      private

      # @param name [String] a stripped language name
      # @return [Array<String>, nil] what's wrong with it, or nil if valid
      def name_errors(name)
        if name.empty? then ["must be filled"]
        elsif name.length > MAX_NAME then ["must be at most #{MAX_NAME} characters"]
        end
      end

      def db = languages.dataset.db
    end
  end
end
