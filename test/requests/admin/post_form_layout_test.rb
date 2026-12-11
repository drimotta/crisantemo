# frozen_string_literal: true

require "test_helper"

# The post editor's look (docs/user-stories/v0.1.0/03-writing-posts.md):
# borderless fields without visible captions, laid out and typeset like
# the published post. Captions stay for assistive tech, visually hidden.
# The scripted parts (tag picker, image picker, counters, body tabs) are
# driven in test/features/post_editor_feature_test.rb.
class AdminPostFormLayoutTest < AdminRequestTest
  setup do
    sign_in_as_admin
    admin_get "/admin/posts/new"
  end

  def form = html.at_css("main form")
  def field(name) = form.at_css("[name='#{name}']:not([type=hidden])")

  # The label of a field, which must exist for screen readers.
  def label_of(name)
    form.at_css("label[for='#{field(name)["id"]}']") or flunk "#{name} needs a label"
  end

  def assert_bare(name, placeholder: nil)
    assert_includes field(name)["class"].to_s.split, "bare", "#{name} is borderless"
    assert_includes label_of(name)["class"].to_s.split, "sr-only", "#{name}'s caption is visually hidden"
    assert_equal placeholder, field(name)["placeholder"] if placeholder
  end

  test "groups the fields in the order of the published post" do
    groups = form.css("> .post-editor-group").map { |group|
      group.css("[name]:not([type=hidden])").map { _1["name"] }
    }

    assert_equal [%w[title], %w[slug published_at language tags], %w[image image_alt abstract lead], %w[body]],
                 groups
    assert_empty form.css("hr"), "groups are set apart by space, not rules"
  end

  test "the title is set like the post's heading, with a Title placeholder" do
    assert_bare "title", placeholder: "Title"
    assert_includes field("title")["class"].split, "post-title"
  end

  test "the slug uses the code font, with a /post-slug placeholder" do
    assert_bare "slug", placeholder: "/post-slug"
    assert_includes field("slug")["class"].split, "code"
  end

  test "the publication date is only the date and time picker" do
    assert_equal "datetime-local", field("published_at")["type"]
    assert_includes label_of("published_at")["class"].split, "sr-only"
    hint = form.at_css("##{field("published_at")["aria-describedby"]}")
    assert_includes hint["class"].split, "sr-only", "the time zone is still announced"
  end

  test "the tags field works as text and carries the suggestions URL for the picker" do
    picker = form.at_css("[data-tag-picker]")
    assert_equal "/admin/tags/suggestions", picker["data-suggestions-url"]
    assert picker.at_css("input[name=tags]"), "without scripts, tags are typed separated by commas"
    assert_bare "tags", placeholder: "Tags"
  end

  test "the image picker is a 16:10 frame with the required alt text below it" do
    picker = form.at_css("[data-image-picker]")
    assert picker.at_css("input[type=file][name=image]")
    assert picker.at_css(".image-frame"), "the frame keeps the 16:10 shape"
    assert_bare "image_alt"
    assert_match(/description/i, field("image_alt")["placeholder"])
    assert_equal "image_alt", picker.next_element.at_css("[name]")&.[]("name"), "the caption sits right below the image"
  end

  test "the image and its description form one column, the abstract and lead another" do
    media = form.at_css(".post-editor-media")
    assert_equal %w[image image_alt], media.css(".post-editor-media-image [name]").map { _1["name"] }
    assert_equal %w[abstract lead], media.css(".post-editor-media-text [name]").map { _1["name"] }
  end

  test "the alt text shows only with an image: the picker says whether there is one" do
    refute form.at_css("[data-image-picker]").key?("data-has-image")
    assert form.at_css("[data-image-alt] input[name=image_alt]"), "admin.css hides it while there is no image"
  end

  test "the abstract counts down the characters left" do
    assert_bare "abstract", placeholder: "Abstract"
    assert_equal "textarea", field("abstract").name
    assert_includes field("abstract")["class"].split, "summary"
    counter = form.at_css("[data-counter-for='#{field("abstract")["id"]}']")
    assert_equal "140 characters left", counter.text.strip
  end

  test "the lead is a single line set like the published lead" do
    assert_bare "lead", placeholder: "Lead"
    assert field("lead").key?("data-single-line")
    assert_includes field("lead")["class"].split, "lead"
  end

  test "the body opens in the Markdown editor, with Edit and Preview tabs for scripts" do
    assert_bare "body"
    assert_includes field("body")["class"].split, "body"
    editor = form.at_css("[data-body-editor]")
    assert_equal "/admin/markdown-preview", editor["data-preview-url"]
    tabs = editor.css("[role=tab]")
    assert_equal %w[Edit Preview], tabs.map { _1.text.strip }
    assert editor.at_css("[role=tablist]").key?("hidden"), "tabs appear only with scripts"
    assert editor.at_css(".body[data-body-preview]").key?("hidden")
  end
end
