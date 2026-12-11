# frozen_string_literal: true

require "dry/monads"

module Crisantemo
  module Content
    # Every change an admin makes to posts: creating them, saving and
    # publishing translations, scheduling, slugs, tags, version restores,
    # soft deletion.
    #
    # Rules (docs/user-stories/v0.1.0/03-writing-posts.md):
    # - Every save adds a version; history is never rewritten.
    # - A saved version is a draft until published; readers see the
    #   translation's published version only.
    # - Translations are published independently.
    # - A minor edit doesn't move the "edited on" date.
    # - A slug change keeps the old slug, which then redirects.
    # - A post may have an accompanying image (an upload). While it has
    #   one, every version of a translation describes it with alt text.
    # - An abstract is at most MAX_ABSTRACT characters, short enough for
    #   social media embeds (it becomes the page's og:description).
    #
    # Methods return Success(value) or Failure(errors), where errors maps a
    # field to its messages.
    class PostEditor
      include Dry::Monads[:result]
      include Deps["clock", "content.slug_policy", "content.image_check", "repos.settings_repo",
                   "repos.language_repo", "relations.posts"]

      MAX_TITLE = 200
      MAX_ABSTRACT = 140
      TAG_FORMAT = SlugPolicy::FORMAT

      # Creates a post with its first draft, in the default language or in
      # another enabled one (readers of other languages then get it as a
      # fallback, see Content::LanguageFallback).
      #
      # @param tags [String] comma-separated tag slugs
      # @param language [String, nil] the first translation's language code;
      #   nil or blank means the default language
      # @param image [PostImageUploader::Attacher] holding the chosen file,
      #   or none (see PostImage#attacher); validated here, stored on success
      # @return [Success(Integer)] the post id
      def create(slug:, published_at:, tags:, user_id:, title:, abstract:, lead:, body:, image:, image_alt:,
                 language: nil)
        language = language.to_s.strip.empty? ? language_repo.default_code : language.to_s
        errors = meta_errors(slug:, published_at:, tags:).merge(image_errors(image))
          .merge(content_errors(title:, abstract:, body:, image_alt:, image: !image.file.nil?))
          .merge(language_errors(language))
        return Failure(errors) unless errors.empty?

        image.finalize
        db.transaction do
          now = clock.call
          id = db[:posts].insert(published_at:, image_data: image.column_data, created_at: now, updated_at: now)
          db[:slugs].insert(slug:, post_id: id, current: true)
          translation_id = db[:post_translations].insert(post_id: id, language_code: language)
          insert_version(translation_id, user_id:, title:, abstract:, lead:, body:, image_alt:)
          replace_tags(id, tags)
          Success(id)
        end
      end

      # Updates slug, publication date, tags and image.
      #
      # @param image [PostImageUploader::Attacher] loaded with the post's
      #   image, holding a new file if one was chosen, or emptied
      #   (`attach(nil)`) to remove it; a replaced or removed file is
      #   deleted once the post is saved
      # @return [Success(Integer)]
      def update(id, slug:, published_at:, tags:, image:)
        return Failure(post: ["not found"]) unless db[:posts].where(id:).count.positive?

        errors = meta_errors(slug:, published_at:, tags:, post_id: id).merge(image_errors(image))
        return Failure(errors) unless errors.empty?

        image.finalize
        db.transaction do
          change_slug(id, slug)
          db[:posts].where(id:).update(published_at:, image_data: image.column_data, updated_at: clock.call)
          replace_tags(id, tags)
        end
        Success(id)
      end

      # Saves the post edit page's single form: slug, publication date,
      # tags and image (as #update) together with the text of one
      # translation (as #save_translation). Both are checked first, and
      # either everything is saved or nothing is.
      #
      # A new draft version is added only when the text differs from the
      # newest version, so changing just a tag doesn't mark a published
      # post as having unpublished changes.
      #
      # @param language [String] the translation the text belongs to
      # @param image [PostImageUploader::Attacher] as for #update; alt text
      #   is required when the post will have an image
      # @return [Success(Integer)] the post id
      # @example
      #   editor.edit(id, language: "en", user_id:, slug: "hello", published_at:, tags: "ruby",
      #                   image:, title: "Hello", image_alt: "", abstract: "", lead: "", body: "Hi.")
      def edit(id, language:, user_id:, slug:, published_at:, tags:, image:, title:, image_alt:, abstract:, lead:,
               body:)
        return Failure(post: ["not found"]) unless db[:posts].where(id:).count.positive?

        text = {title:, abstract:, lead:, body:, image_alt:}
        errors = meta_errors(slug:, published_at:, tags:, post_id: id).merge(image_errors(image))
          .merge(language_errors(language))
          .merge(content_errors(title:, abstract:, body:, image_alt:, image: !image.file.nil?))
        return Failure(errors) unless errors.empty?

        image.finalize
        db.transaction do
          change_slug(id, slug)
          db[:posts].where(id:).update(published_at:, image_data: image.column_data, updated_at: clock.call)
          replace_tags(id, tags)
          translation_id = db[:post_translations].where(post_id: id, language_code: language).get(:id) ||
                           db[:post_translations].insert(post_id: id, language_code: language)
          insert_version(translation_id, user_id:, **text) if text_changed?(translation_id, text)
        end
        Success(id)
      end

      # Saves a new version of a translation, creating the translation if
      # needed. The version is a draft until published.
      #
      # @return [Success(Integer)] the version id
      def save_translation(id, language:, title:, abstract:, lead:, body:, user_id:, image_alt:)
        return Failure(post: ["not found"]) unless db[:posts].where(id:).count.positive?

        errors = language_errors(language)
        return Failure(errors) unless errors.empty?

        image = !db[:posts].where(id:).get(:image_data).nil?
        errors = content_errors(title:, abstract:, body:, image_alt:, image:)
        return Failure(errors) unless errors.empty?

        db.transaction do
          translation_id = db[:post_translations].where(post_id: id, language_code: language).get(:id) ||
                           db[:post_translations].insert(post_id: id, language_code: language)
          Success(insert_version(translation_id, user_id:, title:, abstract:, lead:, body:, image_alt:))
        end
      end

      # Publishes the newest version of a translation.
      #
      # @param minor [Boolean] a minor edit doesn't change the edit note
      # @return [Success(Integer)] the published version id
      def publish(id, language:, minor: false)
        translation = db[:post_translations].where(post_id: id, language_code: language).first
        return Failure(translation: ["not found"]) unless translation

        latest = db[:post_versions].where(post_translation_id: translation[:id]).order(Sequel.desc(:id)).first
        return Success(latest[:id]) if translation[:published_version_id] == latest[:id]

        # A version published before (the post was unpublished since) goes
        # back up as it was: restamping it would count as a new edit and
        # show an "edited on" note for unchanged text.
        if latest[:published_at]
          db[:post_translations].where(id: translation[:id]).update(published_version_id: latest[:id])
          return Success(latest[:id])
        end

        db.transaction do
          db[:post_versions].where(id: latest[:id]).update(published_at: clock.call, minor:)
          db[:post_translations].where(id: translation[:id]).update(published_version_id: latest[:id])
        end
        Success(latest[:id])
      end

      # Returns a post to the draft state: none of its translations is
      # published any more, so readers can't find it anywhere. Versions and
      # their publication history are kept; publishing again brings the
      # text back (see #publish).
      #
      # @param id [Integer] the post
      # @return [Success(Integer)] the post id, also for a post already in
      #   draft; Failure for an unknown post
      def unpublish(id)
        return Failure(post: ["not found"]) unless db[:posts].where(id:).count.positive?

        db[:post_translations].where(post_id: id).update(published_version_id: nil)
        Success(id)
      end

      # Copies an old version into a new draft version.
      #
      # @return [Success(Integer)] the new version id
      def restore_version(version_id, user_id:)
        version = db[:post_versions].where(id: version_id).first
        return Failure(version: ["not found"]) unless version

        Success(insert_version(version[:post_translation_id], user_id:, title: version[:title],
                                                              abstract: version[:abstract], lead: version[:lead],
                                                              body: version[:body], image_alt: version[:image_alt]))
      end

      # Soft-deletes a post: every URL answers 404 until restored.
      def delete(id) = set_deleted(id, clock.call)

      # Restores a soft-deleted post.
      def restore(id) = set_deleted(id, nil)

      private

      def db = posts.dataset.db

      def set_deleted(id, deleted_at)
        updated = db[:posts].where(id:).update(deleted_at:, updated_at: clock.call)
        updated.positive? ? Success(id) : Failure(post: ["not found"])
      end

      def insert_version(translation_id, user_id:, title:, abstract:, lead:, body:, image_alt:)
        db[:post_versions].insert(
          post_translation_id: translation_id, user_id:,
          title: title.to_s.strip, abstract: blank_to_nil(abstract), lead: blank_to_nil(lead),
          body: body.to_s, image_alt: blank_to_nil(image_alt), created_at: clock.call
        )
      end

      def blank_to_nil(value) = value.to_s.strip.empty? ? nil : value.to_s.strip

      # Whether `text` would save differently from the translation's newest
      # version (or there is none). Compares values as #insert_version
      # stores them, so a trailing space alone isn't a change.
      def text_changed?(translation_id, text)
        latest = db[:post_versions].where(post_translation_id: translation_id).order(Sequel.desc(:id)).first
        return true unless latest

        stored = {title: text[:title].to_s.strip, abstract: blank_to_nil(text[:abstract]),
                  lead: blank_to_nil(text[:lead]), body: text[:body].to_s, image_alt: blank_to_nil(text[:image_alt])}
        stored.any? { |key, value| latest[key] != value }
      end

      def meta_errors(slug:, published_at:, tags:, post_id: nil)
        errors = {}
        if (problem = slug_policy.problem(slug.to_s, post_id:))
          errors[:slug] = [problem]
        end
        errors[:published_at] = ["must be a valid date and time"] unless published_at.is_a?(Time)
        bad_tags = parse_tags(tags).reject { TAG_FORMAT.match?(_1) }
        errors[:tags] = ["must be lowercase words joined by hyphens: #{bad_tags.join(", ")}"] unless bad_tags.empty?
        errors
      end

      def language_errors(code)
        language_repo.all.any? { _1.code == code && _1.enabled } ? {} : {language: ["is not an enabled language"]}
      end

      # Shrine's own errors (type, size). No file at all is fine: the image
      # is optional.
      def image_errors(image) = image.errors.empty? ? {} : {image: image.errors}

      # @param image [Boolean] whether the post has (or is getting) an
      #   image, which then needs alt text
      def content_errors(title:, abstract:, body:, image_alt:, image:)
        errors = {}
        # Counted as characters after trimming, as stored (see insert_version).
        if abstract.to_s.strip.length > MAX_ABSTRACT
          errors[:abstract] = ["must be at most #{MAX_ABSTRACT} characters"]
        end
        errors[:image_alt] = ["must be filled"] if image && image_alt.to_s.strip.empty?
        if title.to_s.strip.empty?
          errors[:title] = ["must be filled"]
        elsif title.to_s.strip.length > MAX_TITLE
          errors[:title] = ["must be at most #{MAX_TITLE} characters"]
        end
        problems = image_check.call(body.to_s, allowed_hosts: settings_repo.site.image_hosts)
        errors[:body] = problems unless problems.empty?
        errors
      end

      def parse_tags(tags) = tags.to_s.split(",").map { _1.strip.downcase }.reject(&:empty?).uniq

      # Makes `slug` current. A post's own old slug is reused; any other new
      # slug is added. Earlier slugs stay, pointing to the post (no chains).
      def change_slug(id, slug)
        return if db[:slugs].where(post_id: id, current: true).get(:slug) == slug

        db[:slugs].where(post_id: id).update(current: false)
        if db[:slugs].where(post_id: id, slug:).count.positive?
          db[:slugs].where(post_id: id, slug:).update(current: true)
        else
          db[:slugs].insert(slug:, post_id: id, current: true)
        end
      end

      # Tags are created on first use, named after their slug in the
      # default language until renamed in the tag admin.
      def replace_tags(id, tags)
        default = language_repo.default_code
        db[:post_tags].where(post_id: id).delete
        parse_tags(tags).each do |tag_slug|
          tag_id = db[:tags].where(slug: tag_slug).get(:id) || db[:tags].insert(slug: tag_slug)
          if db[:tag_names].where(tag_id:, language_code: default).count.zero?
            db[:tag_names].insert(tag_id:, language_code: default, name: tag_slug)
          end
          db[:post_tags].insert(post_id: id, tag_id:)
        end
      end
    end
  end
end
