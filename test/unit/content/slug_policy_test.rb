# frozen_string_literal: true

require "test_helper"

# Drives the slug rules in docs/DESCRIPTION.md (Languages and URLs):
# one namespace for posts and pages, reserved route names.
class SlugPolicyTest < DBTest
  def policy = Hanami.app["content.slug_policy"]

  setup do
    create_language("en")
    create_language("pt-br")
  end

  test "accepts lowercase words joined by hyphens" do
    assert_nil policy.problem("my-first-post")
    assert_nil policy.problem("post-2026")
  end

  test "rejects badly formed slugs" do
    ["", "Has Caps", "two  words", "-leading", "trailing-", "a--b", "ação", "a/b", "x" * 101].each do |slug|
      refute_nil policy.problem(slug), slug.inspect
    end
  end

  test "rejects reserved route names and language codes" do
    %w[admin archive tags search feed sitemap-xml en pt-br assets].each do |slug|
      refute_nil policy.problem(slug), slug
    end
  end

  test "rejects slugs used by a post or a page, current or old" do
    create_post(slug: "taken", old_slugs: %w[was-taken])
    create_page(slug: "about")

    %w[taken was-taken about].each { refute_nil policy.problem(_1), _1 }
  end

  test "allows a post to keep or return to its own slugs" do
    post_id = create_post(slug: "mine", old_slugs: %w[my-old])

    assert_nil policy.problem("mine", post_id:)
    assert_nil policy.problem("my-old", post_id:)
  end
end
