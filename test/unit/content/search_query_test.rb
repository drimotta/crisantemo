# frozen_string_literal: true

require "test_helper"

# Drives docs/user-stories/v0.1.0/07-search.md: odd input is searched
# literally, never interpreted as FTS5 syntax.
class SearchQueryTest < Hanami::Minitest::Test
  def build(text) = Crisantemo::Content::SearchQuery.new(text)

  test "quotes every word and joins them, so all must match" do
    assert_equal '"ruby" "hanami"', build("ruby  hanami").to_fts
  end

  test "keeps FTS5 operators and punctuation as literal text" do
    assert_equal '"NEAR" "OR" "a*" "(b)" "c:d"', build("NEAR OR a* (b) c:d").to_fts
  end

  test "escapes double quotes inside words" do
    assert_equal '"say""hi"""', build('say"hi"').to_fts
  end

  test "is blank for empty or whitespace-only input" do
    assert build(nil).blank?
    assert build("   ").blank?
    refute build("x").blank?
  end

  test "truncates input to the maximum length" do
    query = build("a" * 500)

    assert_equal Crisantemo::Content::SearchQuery::MAX_LENGTH, query.text.length
  end

  test "keeps the visible text trimmed for redisplay" do
    assert_equal "ruby hanami", build("  ruby hanami ").text
  end
end
