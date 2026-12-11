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

  def post_image = Hanami.app["content.post_image"]

  # An attacher holding a newly chosen file, as the admin action builds it.
  def new_image(path = UploadHelpers.png) = post_image.attacher.tap { _1.assign(File.open(path, "rb")) }

  # An attacher holding the post's saved image.
  def current_image(id) = post_image.attacher(Hanami.app["repos.admin_post_repo"].find(id).image_data)

  def admin_image_path(id) = post_image.image(Hanami.app["repos.admin_post_repo"].find(id).image_data).path

  def create(**overrides)
    @editor.create(slug: "hello", published_at: Time.utc(2026, 5, 1), tags: "ruby, web", user_id: @user_id,
                   title: "Hello", abstract: "", lead: "Lead.", body: "Body.",
                   image: new_image, image_alt: "A white chrysanthemum", **overrides)
  end

  def update(id, slug: "hello", **overrides)
    @editor.update(id, slug:, published_at: Time.utc(2026, 5, 1), tags: "ruby", **overrides)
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

  test "a new post starts in the default language, and its new tags are named in it" do
    make_default_language("pt-br")

    id = create(tags: "novo").value!

    assert_equal ["pt-br"], Hanami.app["repos.admin_post_repo"].find(id).translations.keys
    tag_id = Hanami.app["relations.tags"].dataset.where(slug: "novo").get(:id)
    assert_equal [["pt-br", "novo"]], Hanami.app["relations.tag_names"].dataset.where(tag_id:)
      .select_map([:language_code, :name])
  end

  test "a new post can start in any enabled language, and readers of others get it as a fallback" do
    id = create(language: "pt-br", title: "Olá").value!
    @editor.publish(id, language: "pt-br")

    assert_equal ["pt-br"], Hanami.app["repos.admin_post_repo"].find(id).translations.keys
    assert_equal ["Olá", "pt-br", true], find("hello", language: "en").then { [_1.title, _1.language, _1.fallback?] }
  end

  test "a new post can't start in an unknown or disabled language" do
    create_language("de", name: "Deutsch", enabled: false, position: 2)

    %w[xx de].each do |code|
      assert_equal ["is not an enabled language"], create(language: code).failure[:language], code
    end
  end

  test "rejects invalid input" do
    result = create(slug: "Bad Slug", title: "", body: "![](http://x.example/a.jpg)")

    assert result.failure?
    assert result.failure.key?(:slug)
    assert result.failure.key?(:title)
    assert_equal 2, result.failure[:body].size, "https and alt text problems"
  end

  test "the image is optional, and so is alt text without one" do
    result = create(image: post_image.attacher, image_alt: "")

    assert result.success?
    assert_nil Hanami.app["repos.admin_post_repo"].find(result.value!).image_data
    @editor.publish(result.value!, language: "en")
    assert_nil find("hello").image
  end

  test "an abstract is at most 140 characters, to fit social media embeds" do
    first = create(abstract: "ã" * 140)
    assert first.success?, "140 characters, accents counting once"

    result = create(slug: "longer", abstract: "a" * 141)
    assert_equal ["must be at most 140 characters"], result.failure[:abstract]

    id = first.value!
    result = @editor.save_translation(id, language: "pt-br", title: "Olá", image_alt: "Alt", abstract: "a" * 141,
                                          lead: "", body: "Corpo.", user_id: @user_id)
    assert_equal ["must be at most 140 characters"], result.failure[:abstract]
  end

  test "an image needs its alt text" do
    result = create(image_alt: " ")

    assert_equal ["must be filled"], result.failure[:image_alt]
  end

  test "the image must really be a picture, whatever its name says" do
    problems = create(image: new_image(UploadHelpers.fake_png)).failure[:image]

    assert_equal 1, problems.size
    assert_includes problems.first, "JPEG, PNG, WebP, AVIF or GIF"
  end

  test "the image is stored with its size, and readers get the alt text of the translation shown" do
    id = create(image: new_image(UploadHelpers.png(width: 6, height: 4))).value!
    @editor.publish(id, language: "en")
    @editor.save_translation(id, language: "pt-br", title: "Olá", image_alt: "Um crisântemo branco",
                                 abstract: "", lead: "", body: "Corpo.", user_id: @user_id)
    @editor.publish(id, language: "pt-br")

    image = find("hello").image
    assert_match %r{\A/uploads/store/\h+\.png\z}, image.path
    assert_equal [6, 4], [image.width, image.height]
    assert File.file?(File.join(ENV.fetch("UPLOADS_DIR"), image.path.delete_prefix("/uploads"))), "stored on disk"
    assert_equal "A white chrysanthemum", find("hello").image_alt
    assert_equal "Um crisântemo branco", find("hello", language: "pt-br").image_alt
    entry = post_repo.listing(language: "pt-br", now: NOW, page: 1).entries.first
    assert_equal [image.path, "Um crisântemo branco"], [entry.image.path, entry.image_alt]
  end

  test "every translation version needs its alt text while the post has an image" do
    id = create.value!

    result = @editor.save_translation(id, language: "pt-br", title: "Olá", image_alt: " ", abstract: "",
                                          lead: "", body: "Corpo.", user_id: @user_id)
    assert_equal ["must be filled"], result.failure[:image_alt]
  end

  test "a post without an image needs no alt text in its translations" do
    id = create(image: post_image.attacher, image_alt: "").value!

    result = @editor.save_translation(id, language: "pt-br", title: "Olá", image_alt: "", abstract: "",
                                          lead: "", body: "Corpo.", user_id: @user_id)
    assert result.success?
  end

  test "updating the post keeps the image, or replaces it and deletes the old file" do
    id = create.value!
    old_path = admin_image_path(id)

    assert update(id, image: current_image(id)).success?
    assert_equal old_path, admin_image_path(id), "no new file keeps the image"

    assert update(id, image: current_image(id).tap { _1.assign(File.open(UploadHelpers.png(width: 2, height: 2), "rb")) }).success?
    refute_equal old_path, admin_image_path(id)
    refute File.exist?(File.join(ENV.fetch("UPLOADS_DIR"), old_path.delete_prefix("/uploads"))), "the old file is deleted"
  end

  test "a post without an image can be updated without one" do
    id = create_post(slug: "old", published_at: Time.utc(2026, 5, 1))

    assert update(id, slug: "old", image: current_image(id)).success?
    assert_nil Hanami.app["repos.admin_post_repo"].find(id).image_data
  end

  test "removing the image clears it and deletes the file" do
    id = create.value!
    old_path = admin_image_path(id)

    assert update(id, image: current_image(id).tap { _1.attach(nil) }).success?
    assert_nil Hanami.app["repos.admin_post_repo"].find(id).image_data
    refute File.exist?(File.join(ENV.fetch("UPLOADS_DIR"), old_path.delete_prefix("/uploads"))), "the file is deleted"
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

    @editor.save_translation(id, language: "en", title: "Hello", image_alt: "Alt", abstract: "", lead: "", body: "Changed.", user_id: @user_id)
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
    @editor.save_translation(id, language: "en", title: "Hello", image_alt: "Alt", abstract: "", lead: "", body: "Typo fixed.", user_id: @user_id)

    @editor.publish(id, language: "en", minor: true)

    assert_nil find("hello", now: @clock.now).edited_at
  end

  test "translations are added and published independently" do
    id = create.value!
    @editor.publish(id, language: "en")

    result = @editor.save_translation(id, language: "pt-br", title: "Olá", image_alt: "Alt", abstract: "", lead: "", body: "Corpo.", user_id: @user_id)
    assert result.success?
    assert find("hello", language: "pt-br").fallback?, "the draft translation isn't public yet"

    @editor.publish(id, language: "pt-br")
    assert_equal "Olá", find("hello", language: "pt-br").title
  end

  test "only enabled languages can get translations" do
    id = create.value!

    assert @editor.save_translation(id, language: "xx", title: "X", image_alt: "Alt", abstract: "", lead: "", body: "", user_id: @user_id).failure?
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

    assert update(id, slug: "hi", image: current_image(id)).success?
    update(id, slug: "hey", image: current_image(id))

    assert_equal "hey", find("hey").slug
    assert_equal "hey", find("hello").slug
    assert_equal "hey", find("hi").slug
    assert_equal %w[ruby], Hanami.app["repos.admin_post_repo"].find(id).tags
  end

  test "restoring an old version makes it a new draft without rewriting history" do
    id = create.value!
    @editor.save_translation(id, language: "en", title: "Hello", image_alt: "Alt", abstract: "", lead: "", body: "Second.", user_id: @user_id)
    first = Hanami.app["repos.admin_post_repo"].find(id).translations["en"].versions.last

    @editor.restore_version(first.id, user_id: @user_id)

    versions = Hanami.app["repos.admin_post_repo"].find(id).translations["en"].versions
    assert_equal 3, versions.size
    assert_equal "Body.", versions.first.body
    assert_equal "A white chrysanthemum", versions.first.image_alt, "the alt text is restored too"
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
