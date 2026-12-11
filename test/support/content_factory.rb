# frozen_string_literal: true

# Test-data builders for public content (languages, posts, tags).
#
# They write straight through ROM relations so tests for read-side code do
# not depend on the admin write path. Included in DBTest and RequestTest
# (see test/support/db.rb).
module ContentFactory
  # Inserts a language unless it already exists. English is the default,
  # as the seeds make it.
  #
  # @return [String] the language code
  def create_language(code, name: code.upcase, enabled: true, position: 0, default: code == "en")
    languages = Hanami.app["relations.languages"]
    languages.insert(code:, name:, enabled:, position:, default:) unless languages.by_pk(code).one
    code
  end

  # Makes `code` the default language, as the admin's languages page does.
  def make_default_language(code)
    relation(:languages).dataset.update(default: Sequel.expr(:code) =~ code)
  end

  # Creates a post with translations, tags and a current slug.
  #
  # @param translations [Hash{String => Hash}] language code => attributes:
  #   :title, :abstract, :lead, :body, :image_alt, :published (default true),
  #   and :edits, a list of later versions ({body:, minor:, published_at:})
  # @param tags [Array<String, Hash>] tag slugs, or {slug:, names: {code => name}}
  # @param old_slugs [Array<String>] earlier slugs that should redirect
  # @param image_data [String, nil] Shrine JSON for the image (see
  #   UploadHelpers#stored_image_data); nil builds a post
  #   saved before images were required
  # @return [Integer] the post id
  def create_post(slug:, published_at: Time.utc(2026, 1, 1), deleted_at: nil,
                  translations: {"en" => {}}, tags: [], old_slugs: [], image_data: nil)
    now = Time.now.utc
    post_id = relation(:posts).insert(published_at:, deleted_at:, image_data:, created_at: now, updated_at: now)

    relation(:slugs).insert(slug:, post_id:, current: true)
    old_slugs.each { relation(:slugs).insert(slug: _1, post_id:, current: false) }

    translations.each do |code, attrs|
      create_language(code)
      add_translation(post_id, code, attrs, published_at)
    end

    tags.each { tag_post(post_id, _1) }
    post_id
  end

  # Creates a static page with translations and a current slug.
  #
  # @param translations [Hash{String => Hash}] language code => :title, :lead, :body
  # @return [Integer] the page id
  def create_page(slug:, deleted_at: nil, translations: {"en" => {}})
    now = Time.now.utc
    page_id = relation(:pages).insert(deleted_at:, created_at: now, updated_at: now)
    relation(:slugs).insert(slug:, page_id:, current: true)

    translations.each do |code, attrs|
      create_language(code)
      relation(:page_translations).insert(
        page_id:, language_code: code,
        title: attrs.fetch(:title, "Page #{code}"), lead: attrs[:lead],
        body: attrs.fetch(:body, "Page body #{code}."), updated_at: now
      )
    end
    page_id
  end

  private

  def relation(name) = Hanami.app["relations.#{name}"]

  def add_translation(post_id, code, attrs, published_at)
    translation_id = relation(:post_translations).insert(post_id:, language_code: code)
    published = attrs.fetch(:published, true)

    version_id = relation(:post_versions).insert(
      post_translation_id: translation_id,
      title: attrs.fetch(:title, "Title #{code}"),
      abstract: attrs[:abstract],
      lead: attrs[:lead],
      body: attrs.fetch(:body, "Body #{code}."),
      image_alt: attrs[:image_alt],
      created_at: published_at,
      published_at: (published ? published_at : nil)
    )

    attrs.fetch(:edits, []).each do |edit|
      version_id = relation(:post_versions).insert(
        post_translation_id: translation_id,
        title: attrs.fetch(:title, "Title #{code}"),
        body: edit.fetch(:body, "Edited."),
        minor: edit.fetch(:minor, false),
        created_at: edit.fetch(:published_at),
        published_at: edit.fetch(:published_at)
      )
    end

    return unless published

    relation(:post_translations).by_pk(translation_id).update(published_version_id: version_id)
  end

  def tag_post(post_id, tag)
    tag = {slug: tag, names: {}} if tag.is_a?(String)
    tag_id = relation(:tags).where(slug: tag[:slug]).one&.fetch(:id) ||
             relation(:tags).insert(slug: tag[:slug])

    tag[:names].each do |code, name|
      create_language(code)
      relation(:tag_names).insert(tag_id:, language_code: code, name:)
    end
    relation(:post_tags).insert(post_id:, tag_id:)
  end
end
