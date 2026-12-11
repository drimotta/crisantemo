# frozen_string_literal: true

require "test_helper"

# Drives docs/user-stories/v0.1.0/05-reading.md (POST PAGE) and the slug and
# edit-note rules in 03-writing-posts.md.
class PostRepoFindTest < DBTest
  NOW = Time.utc(2026, 6, 1, 12, 0, 0)
  PUBLISHED_AT = Time.utc(2026, 1, 1)
  PostRepo = Crisantemo::Repos::PostRepo

  setup do
    create_language("en")
    create_language("pt-br")
  end

  def find(slug, language: "en") = Hanami.app["repos.post_repo"].find_public(slug:, language:, now: NOW)

  test "returns the post in the requested language" do
    create_post(slug: "p", published_at: PUBLISHED_AT,
                translations: {"en" => {title: "Hi"}, "pt-br" => {title: "Oi", lead: "Lide", body: "Corpo."}},
                tags: [{slug: "ruby", names: {"pt-br" => "Rubi"}}])

    post = find("p", language: "pt-br")

    assert_instance_of PostRepo::PublicPost, post
    assert_attributes post, slug: "p", title: "Oi", lead: "Lide", body: "Corpo.",
                            published_at: PUBLISHED_AT, language: "pt-br", fallback?: false
    assert_equal %w[Rubi], post.tags.map(&:name)
  end

  test "falls back to English when the requested translation is missing" do
    create_post(slug: "p", translations: {"en" => {title: "Hi"}})

    assert_attributes find("p", language: "pt-br"), title: "Hi", language: "en", fallback?: true
  end

  test "falls back to English when the requested translation is only a draft" do
    create_post(slug: "p", translations: {"en" => {title: "Hi"}, "pt-br" => {published: false}})

    assert_attributes find("p", language: "pt-br"), title: "Hi", fallback?: true
  end

  test "returns nil for unknown, draft, deleted and scheduled posts" do
    create_post(slug: "draft", translations: {"en" => {published: false}})
    create_post(slug: "deleted", deleted_at: NOW)
    create_post(slug: "scheduled", published_at: NOW + 60)

    %w[missing draft deleted scheduled].each { assert_nil find(_1), _1 }
  end

  test "shows the original translation when neither the language nor the default is published" do
    create_post(slug: "p", translations: {"pt-br" => {}})

    post = find("p", language: "de")
    assert_equal ["pt-br", true], [post.language, post.fallback?]
  end

  test "points an old slug to the current one" do
    create_post(slug: "current", old_slugs: %w[first second])

    assert_equal PostRepo::Moved.new(slug: "current"), find("first")
    assert_equal PostRepo::Moved.new(slug: "current"), find("second")
  end

  test "does not redirect old slugs of posts the public can't see" do
    create_post(slug: "current", old_slugs: %w[old], deleted_at: NOW)

    assert_nil find("old")
  end

  test "has no edit date when nothing was published after the publication date" do
    create_post(slug: "p", published_at: PUBLISHED_AT)

    assert_nil find("p").edited_at
  end

  test "shows the date of the latest non-minor edit" do
    create_post(slug: "p", published_at: PUBLISHED_AT, translations: {"en" => {edits: [
      {published_at: Time.utc(2026, 2, 1)},
      {published_at: Time.utc(2026, 3, 1)},
      {published_at: Time.utc(2026, 4, 1), minor: true}
    ]}})

    post = find("p")
    assert_equal Time.utc(2026, 3, 1), post.edited_at
    assert_equal "Edited.", post.body
  end

  test "ignores minor edits entirely" do
    create_post(slug: "p", published_at: PUBLISHED_AT,
                translations: {"en" => {edits: [{published_at: Time.utc(2026, 2, 1), minor: true}]}})

    assert_nil find("p").edited_at
  end
end
