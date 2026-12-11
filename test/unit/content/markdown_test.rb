# frozen_string_literal: true

require "test_helper"

# Drives docs/user-stories/v0.1.0/05-reading.md (CONTENT RENDERING) and
# 10-security.md (markup injection).
class MarkdownTest < Hanami::Minitest::Test
  def render(source) = Crisantemo::Content::Markdown.new.call(source)

  test "renders paragraphs, emphasis and links" do
    assert_includes render("Hello *world*, see [docs](https://example.com)."),
                    '<p>Hello <em>world</em>, see <a href="https://example.com">docs</a>.</p>'
  end

  test "renders tables" do
    html = render("| a | b |\n|---|---|\n| 1 | 2 |\n")

    ["<table>", "<th>a</th>", "<td>2</td>"].each { assert_includes html, _1 }
  end

  test "renders strikethrough" do
    assert_includes render("~~gone~~"), "<del>gone</del>"
  end

  test "renders footnotes" do
    html = render("Claim.[^1]\n\n[^1]: Source.\n")

    ['href="#fn-1"', 'id="fn-1"', "Source."].each { assert_includes html, _1 }
  end

  test "renders blockquotes and inline code" do
    html = render("> quoted `code`")

    assert_includes html, "<blockquote>"
    assert_includes html, "<code>code</code>"
  end

  test "highlights a fenced block whose language is known" do
    html = render("```ruby\nputs :hi\n```\n")

    assert_includes html, 'class="highlight language-ruby"'
    assert_match %r{<span class="nb">puts</span>}, html
  end

  test "shows a block with an unknown language as escaped plain text" do
    html = render("```nosuchlang\n<b>x</b>\n```\n")

    assert_includes html, "&lt;b&gt;x&lt;/b&gt;"
    refute_includes html, "<span"
  end

  test "turns a lone image with a title into a figure with a caption" do
    html = render('![A chrysanthemum](https://img.example/c.jpg "In bloom")')

    assert_includes html, "<figure>"
    assert_includes html, "<figcaption>In bloom</figcaption>"
    assert_includes html, 'alt="A chrysanthemum"'
    refute_includes html, "title="
  end

  test "loads images lazily without sending a referrer" do
    html = render("![x](https://img.example/c.jpg)")

    assert_includes html, 'loading="lazy"'
    assert_includes html, 'referrerpolicy="no-referrer"'
  end

  test "drops images that are not https" do
    %w[http://img.example/c.jpg data:image/png;base64,AAAA javascript:alert(1)].each do |url|
      refute_includes render("![x](#{url})"), "<img", url
    end
  end

  test "never renders raw HTML" do
    html = render("<script>alert(1)</script>\n\n<iframe src=x></iframe> <b onclick=x>hi</b>")

    refute_match(/<script|<iframe|<b|onclick/, html)
  end

  test "neutralizes javascript: links" do
    refute_includes render("[x](javascript:alert(1))"), "javascript:"
  end

  test "keeps event handlers smuggled through alt text inside the escaped alt" do
    html = render('![" onerror="alert(1)](https://img.example/c.jpg)')
    img = Nokogiri::HTML5.fragment(html).at_css("img")

    refute_includes img.attributes.keys, "onerror"
    assert_equal '" onerror="alert(1)', img["alt"]
  end
end
