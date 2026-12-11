# frozen_string_literal: true

require "dry/monads"

module Crisantemo
  module Content
    # Every change an admin makes to static pages.
    #
    # Pages have no drafts and no versions: saving publishes. They share
    # the slug namespace with posts (SlugPolicy).
    class PageEditor
      include Dry::Monads[:result]
      include Deps["clock", "content.slug_policy", "content.image_check", "repos.settings_repo",
                   "repos.language_repo", "relations.pages"]

      MAX_TITLE = 200

      # Creates a page with its translation in the default language.
      #
      # @return [Success(Integer)] the page id
      def create(slug:, title:, lead:, body:)
        errors = slug_errors(slug).merge(content_errors(title:, body:))
        return Failure(errors) unless errors.empty?

        db.transaction do
          now = clock.call
          id = db[:pages].insert(created_at: now, updated_at: now)
          db[:slugs].insert(slug:, page_id: id, current: true)
          db[:page_translations].insert(page_id: id, language_code: language_repo.default_code, title: title.strip,
                                        lead: blank_to_nil(lead), body: body.to_s, updated_at: now)
          Success(id)
        end
      end

      # Changes a page's slug.
      #
      # @return [Success(Integer)]
      def update(id, slug:)
        return Failure(page: ["not found"]) unless exists?(id)

        errors = slug_errors(slug, page_id: id)
        return Failure(errors) unless errors.empty?

        db[:slugs].where(page_id: id).delete
        db[:slugs].insert(slug:, page_id: id, current: true)
        db[:pages].where(id:).update(updated_at: clock.call)
        Success(id)
      end

      # Saves (and so publishes) a translation, creating it if needed.
      #
      # @return [Success(Integer)]
      def save_translation(id, language:, title:, lead:, body:)
        return Failure(page: ["not found"]) unless exists?(id)
        unless language_repo.all.any? { _1.code == language && _1.enabled }
          return Failure(language: ["is not an enabled language"])
        end

        errors = content_errors(title:, body:)
        return Failure(errors) unless errors.empty?

        attrs = {title: title.strip, lead: blank_to_nil(lead), body: body.to_s, updated_at: clock.call}
        dataset = db[:page_translations].where(page_id: id, language_code: language)
        if dataset.count.positive?
          dataset.update(attrs)
        else
          db[:page_translations].insert(attrs.merge(page_id: id, language_code: language))
        end
        Success(id)
      end

      # Soft-deletes a page; its URLs answer 404 and its links disappear.
      def delete(id) = set_deleted(id, clock.call)

      # Restores a soft-deleted page.
      def restore(id) = set_deleted(id, nil)

      private

      def db = pages.dataset.db

      def exists?(id) = db[:pages].where(id:).count.positive?

      def set_deleted(id, deleted_at)
        updated = db[:pages].where(id:).update(deleted_at:, updated_at: clock.call)
        updated.positive? ? Success(id) : Failure(page: ["not found"])
      end

      def blank_to_nil(value) = value.to_s.strip.empty? ? nil : value.to_s.strip

      def slug_errors(slug, page_id: nil)
        problem = slug_policy.problem(slug.to_s, page_id:)
        problem ? {slug: [problem]} : {}
      end

      def content_errors(title:, body:)
        errors = {}
        if title.to_s.strip.empty?
          errors[:title] = ["must be filled"]
        elsif title.to_s.strip.length > MAX_TITLE
          errors[:title] = ["must be at most #{MAX_TITLE} characters"]
        end
        problems = image_check.call(body.to_s, allowed_hosts: settings_repo.site.image_hosts)
        errors[:body] = problems unless problems.empty?
        errors
      end
    end
  end
end
