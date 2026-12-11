# frozen_string_literal: true

require "test_helper"

# Drives docs/user-stories/v0.1.0/03-writing-posts.md (TAGS).
class TagEditorTest < DBTest
  setup do
    create_language("en", name: "English")
    create_language("pt-br", name: "Português", position: 1)
  end

  def editor = Hanami.app["content.tag_editor"]
  def post_repo = Hanami.app["repos.post_repo"]
  def tag_id(slug) = Hanami.app["relations.tags"].where(slug:).one&.fetch(:id)

  test "creates a tag with names per language" do
    result = editor.create(slug: "ruby", names: {"en" => "Ruby", "pt-br" => "Rubi"})

    assert result.success?
    assert_equal "Rubi", post_repo.find_tag(slug: "ruby", language: "pt-br").name
  end

  test "validates slug format, uniqueness and the English name" do
    editor.create(slug: "ruby", names: {"en" => "Ruby"})

    assert editor.create(slug: "Bad Slug", names: {"en" => "x"}).failure?
    assert editor.create(slug: "ruby", names: {"en" => "Again"}).failure?
    assert editor.create(slug: "web", names: {"en" => ""}).failure?
  end

  test "the name in the default language is the required one, and the one others fall back to" do
    make_default_language("pt-br")

    assert editor.create(slug: "web", names: {"en" => "Web", "pt-br" => ""}).failure?
    assert editor.create(slug: "ruby", names: {"pt-br" => "Rubi"}).success?
    assert_equal "Rubi", post_repo.find_tag(slug: "ruby", language: "en").name
  end

  test "renames a tag in any language, removing blank names" do
    id = editor.create(slug: "ruby", names: {"en" => "Ruby", "pt-br" => "Rubi"}).value!

    editor.rename(id, names: {"en" => "Ruby lang", "pt-br" => ""})

    assert_equal "Ruby lang", post_repo.find_tag(slug: "ruby", language: "en").name
    assert_equal "Ruby lang", post_repo.find_tag(slug: "ruby", language: "pt-br").name, "falls back to English"
  end

  test "merging moves posts to the target and redirects the merged slug" do
    create_post(slug: "a", tags: %w[rb])
    create_post(slug: "b", tags: %w[rb ruby])
    create_post(slug: "c", tags: %w[ruby])

    result = editor.merge(tag_id("rb"), into: tag_id("ruby"))

    assert result.success?
    assert_nil tag_id("rb")
    listing = post_repo.listing(language: "en", now: Time.now.utc, page: 1, tag: "ruby")
    assert_equal %w[a b c], listing.entries.map(&:slug).sort
    assert_equal "ruby", Hanami.app["repos.tag_repo"].redirect_for("rb")
  end

  test "merging chains point straight to the final tag" do
    create_post(slug: "a", tags: %w[one two three])
    editor.merge(tag_id("one"), into: tag_id("two"))
    editor.merge(tag_id("two"), into: tag_id("three"))

    assert_equal "three", Hanami.app["repos.tag_repo"].redirect_for("one")
    assert_equal "three", Hanami.app["repos.tag_repo"].redirect_for("two")
  end

  test "a tag can't be merged into itself" do
    id = editor.create(slug: "ruby", names: {"en" => "Ruby"}).value!

    assert editor.merge(id, into: id).failure?
  end
end
