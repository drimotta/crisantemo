# frozen_string_literal: true

require "test_helper"

# PostEditor#unpublish: returning a published post to the draft state
# (docs/user-stories/v0.1.0/03-writing-posts.md), and publishing it again.
class PostEditorUnpublishTest < DBTest
  # Fixed clock, moved forward to tell publication times apart.
  class FixedClock
    attr_accessor :now

    def initialize(now) = @now = now
    def call = now
  end

  def setup
    super
    create_language("en", name: "English")
    create_language("pt-br", name: "Português", position: 1)
    @clock = FixedClock.new(Time.utc(2026, 6, 1, 12))
    @editor = Crisantemo::Content::PostEditor.new(clock: @clock)
    @user_id = Hanami.app["auth.users"].create(display_name: "Ada", email: "ada@example.com",
                                               password: "a long passphrase").value!.id
    @id = @editor.create(slug: "hello", published_at: Time.utc(2026, 5, 1), tags: "", user_id: @user_id,
                         title: "Hello", abstract: "", lead: "", body: "Body.", image_alt: "",
                         image: Hanami.app["content.post_image"].attacher).value!
    @editor.save_translation(@id, language: "pt-br", user_id: @user_id, title: "Olá", abstract: "", lead: "",
                                  body: "Corpo.", image_alt: "")
    %w[en pt-br].each { @editor.publish(@id, language: _1) }
  end

  def detail = Hanami.app["repos.admin_post_repo"].find(@id)
  def find(language) = Hanami.app["repos.post_repo"].find_public(slug: "hello", language:, now: @clock.now)

  test "returns every translation to draft, hiding the post, and keeps its versions" do
    assert @editor.unpublish(@id).success?

    assert_equal({"en" => :draft, "pt-br" => :draft}, detail.translations.transform_values(&:state))
    assert_nil find("en")
    assert_nil find("pt-br")
    assert_equal [1, 1], detail.translations.values.map { _1.versions.size }
  end

  test "publishing the same text again shows no edit note" do
    @editor.unpublish(@id)
    @clock.now += 86_400
    @editor.publish(@id, language: "en")

    assert_equal :published, detail.translations["en"].state
    assert_nil find("en").edited_at, "nothing was edited"
  end

  test "unpublishing a draft changes nothing, and an unknown post fails" do
    @editor.unpublish(@id)

    assert @editor.unpublish(@id).success?
    assert @editor.unpublish(0).failure?
  end
end
