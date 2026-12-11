# frozen_string_literal: true

# Drives docs/user-stories/v0.1.0/05-reading.md (CONTENT RENDERING) and
# 10-security.md (markup injection).
RSpec.describe Crisantemo::Content::Markdown do
  subject(:markdown) { described_class.new }

  def render(source) = markdown.call(source)

  describe "GitHub Flavored Markdown" do
    it "renders paragraphs, emphasis and links" do
      html = render("Hello *world*, see [docs](https://example.com).")

      expect(html).to include("<p>Hello <em>world</em>, see " \
                              '<a href="https://example.com">docs</a>.</p>')
    end

    it "renders tables" do
      html = render("| a | b |\n|---|---|\n| 1 | 2 |\n")

      expect(html).to include("<table>", "<th>a</th>", "<td>2</td>")
    end

    it "renders strikethrough" do
      expect(render("~~gone~~")).to include("<del>gone</del>")
    end

    it "renders footnotes" do
      html = render("Claim.[^1]\n\n[^1]: Source.\n")

      expect(html).to include('href="#fn-1"', 'id="fn-1"', "Source.")
    end

    it "renders blockquotes and inline code" do
      html = render("> quoted `code`")

      expect(html).to include("<blockquote>", "<code>code</code>")
    end
  end

  describe "code blocks" do
    it "highlights a fenced block whose language is known" do
      html = render("```ruby\nputs :hi\n```\n")

      expect(html).to include('class="highlight language-ruby"')
      expect(html).to match(%r{<span class="nb">puts</span>})
    end

    it "shows a block with an unknown language as escaped plain text" do
      html = render("```nosuchlang\n<b>x</b>\n```\n")

      expect(html).to include("&lt;b&gt;x&lt;/b&gt;")
      expect(html).not_to include("<span")
    end
  end

  describe "images" do
    it "turns a lone image with a title into a figure with a caption" do
      html = render('![A chrysanthemum](https://img.example/c.jpg "In bloom")')

      expect(html).to include("<figure>", "<figcaption>In bloom</figcaption>")
      expect(html).to include('alt="A chrysanthemum"')
      expect(html).not_to include("title=")
    end

    it "loads images lazily without sending a referrer" do
      html = render("![x](https://img.example/c.jpg)")

      expect(html).to include('loading="lazy"', 'referrerpolicy="no-referrer"')
    end

    it "drops images that are not https" do
      %w[http://img.example/c.jpg data:image/png;base64,AAAA javascript:alert(1)].each do |url|
        expect(render("![x](#{url})")).not_to include("<img")
      end
    end
  end

  describe "untrusted markup" do
    it "never renders raw HTML" do
      html = render("<script>alert(1)</script>\n\n<iframe src=x></iframe> <b onclick=x>hi</b>")

      expect(html).not_to match(/<script|<iframe|<b|onclick/)
    end

    it "neutralizes javascript: links" do
      expect(render("[x](javascript:alert(1))")).not_to include("javascript:")
    end

    it "strips event handlers smuggled through image alt text" do
      html = render('![" onerror="alert(1)](https://img.example/c.jpg)')
      img = Nokogiri::HTML5.fragment(html).at_css("img")

      # The payload must stay inside the escaped alt text, never become an attribute.
      expect(img.attributes.keys).not_to include("onerror")
      expect(img["alt"]).to eq('" onerror="alert(1)')
    end
  end
end
