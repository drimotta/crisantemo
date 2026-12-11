# frozen_string_literal: true

require "test_helper"

# Drives docs/user-stories/v0.1.0/05-reading.md (INDEX): each entry shows the
# abstract, or else the first prose paragraph of the body as plain text.
class ExcerptTest < Hanami::Minitest::Test
  def excerpt(abstract:, body:) = Crisantemo::Content::Excerpt.new.call(abstract:, body:)

  test "uses the abstract when there is one" do
    assert_equal "The short version.", excerpt(abstract: "  The short version. ", body: "Long body.")
  end

  test "falls back to the first paragraph when the abstract is blank" do
    assert_equal "First.", excerpt(abstract: "  ", body: "First.\n\nSecond.")
    assert_equal "First.", excerpt(abstract: nil, body: "First.")
  end

  test "skips headings, code blocks, quotes and lone images to find prose" do
    body = <<~MD
      # Title

      ![photo](https://img.example/a.jpg)

      ```ruby
      puts 1
      ```

      > A quote.

      The real start.
    MD

    assert_equal "The real start.", excerpt(abstract: nil, body:)
  end

  test "returns plain text without Markdown formatting" do
    body = "Some *emphasis*, a [link](https://x.example), `code`\nand a note.[^1]\n\n[^1]: n"

    assert_equal "Some emphasis, a link, code and a note.", excerpt(abstract: nil, body:)
  end

  test "ignores raw HTML" do
    assert_equal "Hi there.", excerpt(abstract: nil, body: "Hi <b>there</b>.")
  end

  test "returns an empty string when there is no prose" do
    assert_equal "", excerpt(abstract: nil, body: "# Only a heading")
  end
end
