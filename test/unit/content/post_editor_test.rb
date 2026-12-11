# frozen_string_literal: true

require "test_helper"

# Drives docs/user-stories/v0.1.0/03-writing-posts.md below the web layer.
class PostEditorTest < DBTest
  NOW = Time.utc(2026, 6, 1, 12)

  # Fixed clock so publication times are predictable.
  class FixedClock
    attr_accessor :now

    def initialize(now) = @now = now
    def call = now
  end

  def setup
    super
    create_language("en", name: "English")
    create_language("pt-br", name: "Português", position: 1)
    Hanami.app["repos.settings_repo"].update(image_hosts: ["img.example"])
    @clock = FixedClock.new(NOW)
    @editor = Crisantemo::Content::PostEditor.new(clock: @clock)
    @user_id = Hanami.app["auth.users"].create(display_name: "Ada", email: "ada@example.com",
                                               password: "a long passphrase").value!.id
  end

  def post_repo = Hanami.app["repos.post_repo"]
  def find(slug, language: "en", now: NOW) = post_repo.find_public(slug:, language:, now:)

  def create(**overrides)
    @editor.create(slug: "hello", published_at: Time.utc(2026, 5, 1), tags: "ruby, web", user_id: @user_id,
                   title: "Hello", abstract: "", lead: "Lead.", body: "Body.", **overrides)
  end

  test "creates a post as an English draft with a first version" do
    result = create

    assert result.success?
    assert_nil find("hello"), "drafts are not public"
    detail = Hanami.app["repos.admin_post_repo"].find(result.value!)
    assert_equal "hello", detail.slug
    translation = detail.translations.fetch("en")
    assert_equal :draft, translation.state
    assert_equal 1, translation.versions.size
    assert_equal @user_id, translation.versions.first.user_id
    assert_equal %w[ruby web], detail.tags
  end

  test "rejects invalid input" do
    result = create(slug: "Bad Slug", title: "", body: "![](http://x.example/a.jpg)")

    assert result.failure?
    assert result.failure.key?(:slug)
    assert result.failure.key?(:title)
    assert_equal 2, result.failure[:body].size, "https and alt text problems"
  end

  test "publishes the latest version" do
    id = create.value!

    assert @editor.publish(id, language: "en").success?

    post = find("hello")
    assert_equal "Hello", post.title
    assert_nil post.edited_at
  end

  test "a new version stays a draft until published, and then shows the edit note" do
    id = create.value!
    @editor.publish(id, language: "en")
    @clock.now = NOW + 86_400

    @editor.save_translation(id, language: "en", title: "Hello", abstract: "", lead: "", body: "Changed.", user_id: @user_id)
    assert_equal "Body.", find("hello", now: @clock.now).body

    @editor.publish(id, language: "en")
    post = find("hello", now: @clock.now)
    assert_equal "Changed.", post.body
    assert_equal NOW + 86_400, post.edited_at
  end

  test "a minor edit doesn't change the edit note" do
    id = create.value!
    @editor.publish(id, language: "en")
    @clock.now = NOW + 86_400
    @editor.save_translation(id, language: "en", title: "Hello", abstract: "", lead: "", body: "Typo fixed.", user_id: @user_id)

    @editor.publish(id, language: "en", minor: true)

    assert_nil find("hello", now: @clock.now).edited_at
  end

  test "translations are added and published independently" do
    id = create.value!
    @editor.publish(id, language: "en")

    result = @editor.save_translation(id, language: "pt-br", title: "Olá", abstract: "", lead: "", body: "Corpo.", user_id: @user_id)
    assert result.success?
    assert find("hello", language: "pt-br").fallback?, "the draft translation isn't public yet"

    @editor.publish(id, language: "pt-br")
    assert_equal "Olá", find("hello", language: "pt-br").title
  end

  test "only enabled languages can get translations" do
    id = create.value!

    assert @editor.save_translation(id, language: "xx", title: "X", abstract: "", lead: "", body: "", user_id: @user_id).failure?
  end

  test "a future publication date schedules the post" do
    id = create(published_at: NOW + 3600).value!
    @editor.publish(id, language: "en")

    assert_nil find("hello")
    refute_nil find("hello", now: NOW + 3601)
  end

  test "changing the slug keeps the old one as a redirect" do
    id = create.value!
    @editor.publish(id, language: "en")

    assert @editor.update(id, slug: "hi", published_at: Time.utc(2026, 5, 1), tags: "ruby").success?
    @editor.update(id, slug: "hey", published_at: Time.utc(2026, 5, 1), tags: "ruby")

    assert_equal "hey", find("hey").slug
    assert_equal "hey", find("hello").slug
    assert_equal "hey", find("hi").slug
    assert_equal %w[ruby], Hanami.app["repos.admin_post_repo"].find(id).tags
  end

  test "restoring an old version makes it a new draft without rewriting history" do
    id = create.value!
    @editor.save_translation(id, language: "en", title: "Hello", abstract: "", lead: "", body: "Second.", user_id: @user_id)
    first = Hanami.app["repos.admin_post_repo"].find(id).translations["en"].versions.last

    @editor.restore_version(first.id, user_id: @user_id)

    versions = Hanami.app["repos.admin_post_repo"].find(id).translations["en"].versions
    assert_equal 3, versions.size
    assert_equal "Body.", versions.first.body
  end

  test "soft-deleting hides the post everywhere, and restoring brings it back" do
    id = create.value!
    @editor.publish(id, language: "en")

    @editor.delete(id)
    assert_nil find("hello")
    assert Hanami.app["repos.admin_post_repo"].find(id).deleted?

    @editor.restore(id)
    refute_nil find("hello")
  end
end
