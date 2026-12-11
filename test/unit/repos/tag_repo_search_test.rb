# frozen_string_literal: true

require "test_helper"

# Tag suggestions for the post editor's tag field
# (docs/user-stories/v0.1.0/03-writing-posts.md, TAGS): existing slugs
# matching what the admin types.
class TagRepoSearchTest < DBTest
  setup do
    create_language("en")
    %w[ruby ruby-on-rails web-design rust crystal].each { relation(:tags).insert(slug: _1) }
  end

  def search(query, **) = Hanami.app["repos.tag_repo"].search(query, **)

  test "finds slugs containing the query" do
    assert_equal %w[ruby ruby-on-rails], search("rub")
    assert_equal %w[web-design], search("design")
  end

  test "lists slugs starting with the query first, each group by slug" do
    assert_equal %w[ruby ruby-on-rails rust crystal], search("r")
  end

  test "ignores case and surrounding spaces" do
    assert_equal %w[ruby ruby-on-rails], search("  RuB ")
  end

  test "returns nothing for a blank query" do
    assert_empty search("")
    assert_empty search("   ")
  end

  test "treats LIKE wildcards literally" do
    assert_empty search("%")
    assert_empty search("_")
  end

  test "stops at the limit" do
    assert_equal 2, search("r", limit: 2).size
  end
end
