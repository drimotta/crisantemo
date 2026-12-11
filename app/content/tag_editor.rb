# frozen_string_literal: true

require "dry/monads"

module Crisantemo
  module Content
    # Creating, renaming and merging tags.
    #
    # A tag has one slug for every language and a name per language (the one
    # in the default language is required; others fall back to it). Merging moves the
    # posts to the target and keeps the merged slug as a 301 redirect.
    class TagEditor
      include Dry::Monads[:result]
      include Deps["relations.tags", "repos.language_repo"]

      MAX_NAME = 60

      # @param names [Hash{String => String}] language code => name
      # @return [Success(Integer)] the tag id
      def create(slug:, names:)
        slug = slug.to_s.strip
        errors = {}
        errors[:slug] = ["may only contain lowercase letters, digits and single hyphens"] unless SlugPolicy::FORMAT.match?(slug)
        errors[:slug] = ["is already used"] if errors.empty? && (db[:tags].where(slug:).count.positive? ||
                                                                  db[:tag_redirects].where(slug:).count.positive?)
        errors.merge!(name_errors(names))
        return Failure(errors) unless errors.empty?

        db.transaction do
          id = db[:tags].insert(slug:)
          write_names(id, names)
          Success(id)
        end
      end

      # Replaces a tag's names; blank names are removed.
      #
      # @return [Success(Integer)]
      def rename(id, names:)
        return Failure(tag: ["not found"]) unless db[:tags].where(id:).count.positive?

        errors = name_errors(names)
        return Failure(errors) unless errors.empty?

        db.transaction { write_names(id, names) }
        Success(id)
      end

      # Moves every post of `id` to `into`, deletes `id`, and redirects its
      # slug (and any slug that redirected to it) to `into`.
      #
      # @return [Success(Integer)] the target id
      def merge(id, into:)
        return Failure(tag: ["can't be merged into itself"]) if id == into

        source = db[:tags].where(id:).first
        target = db[:tags].where(id: into).first
        return Failure(tag: ["not found"]) unless source && target

        db.transaction do
          db[:post_tags].where(tag_id: id).select_map(:post_id).each do |post_id|
            db[:post_tags].insert_conflict.insert(post_id:, tag_id: into)
          end
          db[:tag_redirects].where(tag_id: id).update(tag_id: into)
          db[:tag_redirects].insert(slug: source[:slug], tag_id: into)
          db[:tags].where(id:).delete
        end
        Success(into)
      end

      private

      def db = tags.dataset.db

      def name_errors(names)
        names = names.to_h
        errors = []
        default = language_repo.all.find(&:default)
        default_code = default&.code || Repos::LanguageRepo::FALLBACK_DEFAULT
        if names[default_code].to_s.strip.empty?
          errors << "#{default&.name || default_code} name must be filled (the default language)"
        end
        errors << "names must be at most #{MAX_NAME} characters" if names.values.any? { _1.to_s.strip.length > MAX_NAME }
        errors.empty? ? {} : {names: errors}
      end

      def write_names(id, names)
        enabled = language_repo.all.map(&:code)
        db[:tag_names].where(tag_id: id).delete
        names.to_h.each do |code, name|
          next if name.to_s.strip.empty? || !enabled.include?(code)

          db[:tag_names].insert(tag_id: id, language_code: code, name: name.to_s.strip)
        end
      end
    end
  end
end
