# frozen_string_literal: true

require "test_helper"

# PostEditor#edit: the post edit page's single save of the post's slug,
# date, tags and image together with its main translation's text
# (docs/user-stories/v0.1.0/03-writing-posts.md).
class PostEditorEditTest < DBTest
  def setup
    super
    create_language("en", name: "English")
    create_language("pt-br", name: "Português", position: 1)
    @editor = Hanami.app["content.post_editor"]
    @user_id = Hanami.app["auth.users"].create(display_name: "Ada", email: "ada@example.com",
                                               password: "a long passphrase").value!.id
    @id = @editor.create(slug: "hello", published_at: Time.utc(2026, 5, 1), tags: "ruby", user_id: @user_id,
                         title: "Hello", abstract: "", lead: "Lead.", body: "Body.", image_alt: "",
                         image: post_image.attacher).value!
    @editor.publish(@id, language: "en")
  end

  def post_image = Hanami.app["content.post_image"]
  def detail = Hanami.app["repos.admin_post_repo"].find(@id)
  def en = detail.translations.fetch("en")

  def edit(**overrides)
    @editor.edit(@id, language: "en", user_id: @user_id, slug: "hello", published_at: Time.utc(2026, 5, 1),
                      tags: "ruby", image: post_image.attacher(detail.image_data),
                      title: "Hello", image_alt: "", abstract: "", lead: "Lead.", body: "Body.", **overrides)
  end

  test "saves the post's details and a new draft of its text in one go" do
    result = edit(slug: "hello-again", tags: "ruby, web", title: "Hello again")

    assert result.success?
    assert_equal ["hello-again", %w[ruby web]], [detail.slug, detail.tags]
    assert_equal ["Hello again", :changed], [en.latest.title, en.state]
  end

  test "adds no version when the text is unchanged, so a published post stays published" do
    edit(tags: "ruby, web")

    assert_equal [1, :published], [en.versions.size, en.state]
    assert_equal %w[ruby web], detail.tags
  end

  test "reports the details' and the text's errors together, and saves neither" do
    result = edit(slug: "Bad Slug", title: "")

    assert_equal %i[slug title], result.failure.keys.sort
    assert_equal ["hello", "Hello"], [detail.slug, en.latest.title]
  end

  test "an image added now needs its alt text" do
    image = post_image.attacher.tap { _1.assign(File.open(UploadHelpers.png, "rb")) }

    assert_equal ["must be filled"], edit(image:).failure[:image_alt]
    assert edit(image: post_image.attacher.tap { _1.assign(File.open(UploadHelpers.png, "rb")) },
                image_alt: "A flower").success?
  end
end
