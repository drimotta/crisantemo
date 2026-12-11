# frozen_string_literal: true

require "test_helper"

# Drives docs/user-stories/v0.1.0/08-sharing-feeds-seo.md.
class SharingFeedsSeoTest < RequestTest
  setup do
    create_language("en", name: "English", position: 0)
    create_language("pt-br", name: "Português", position: 1)
    create_language("de", name: "Deutsch", enabled: false, position: 2)
  end

  def xml = Nokogiri::XML(last_response.body)
  def meta(property) = html.at_css("meta[property='#{property}'], meta[name='#{property}']")&.[]("content")

  # --- sharing ---

  test "a post has a copy-link button for scripts and a Bluesky intent link" do
    create_post(slug: "hello", translations: {"en" => {title: "Hello & co"}})

    get "/hello"

    copy = html.at_css("button[data-copy-link]")
    assert_equal "http://example.org/hello", copy["data-copy-link"]
    assert copy.key?("hidden"), "copy link needs the Clipboard API, so it starts hidden"
    assert html.at_css("##{copy["aria-describedby"]}[aria-live=polite]"), "the confirmation is announced"

    bluesky = html.at_css("a[data-share=bluesky]")
    uri = URI.parse(bluesky["href"])
    assert_equal "bsky.app", uri.host
    assert_equal "/intent/compose", uri.path
    assert_equal "Hello & co http://example.org/hello", URI.decode_www_form(uri.query).to_h["text"]
  end

  test "no third-party scripts are loaded" do
    create_post(slug: "hello")

    get "/hello"

    html.css("script[src]").each { assert _1["src"].start_with?("/"), _1["src"] }
  end

  # --- meta tags ---

  test "a post has a description and Open Graph tags" do
    create_post(slug: "hello", translations: {"en" => {title: "Hello", abstract: "In short."}})

    get "/hello"

    assert_equal "In short.", meta("description")
    assert_equal "Hello", meta("og:title")
    assert_equal "In short.", meta("og:description")
    assert_equal "http://example.org/hello", meta("og:url")
    assert_equal "article", meta("og:type")
    assert_equal "en", meta("og:locale")
    assert_equal "summary", meta("twitter:card")
  end

  test "a post with an image shares it as a large card" do
    create_post(slug: "hello", image_data: stored_image_data,
                translations: {"en" => {image_alt: "A white chrysanthemum"}})

    get "/hello"

    assert_match %r{\Ahttp://example\.org/uploads/store/\h+\.png\z}, meta("og:image")
    assert_equal "A white chrysanthemum", meta("og:image:alt")
    assert_equal "summary_large_image", meta("twitter:card")
  end

  test "the description falls back to the first paragraph" do
    create_post(slug: "hello", translations: {"en" => {body: "# H\n\nFirst para.\n\nSecond."}})

    get "/hello"

    assert_equal "First para.", meta("description")
  end

  test "pages list hreflang alternates for the translations that exist" do
    create_post(slug: "both", translations: {"en" => {}, "pt-br" => {}})
    create_post(slug: "english", translations: {"en" => {}})

    get "/both/pt-br"
    alternates = html.css("link[rel=alternate][hreflang]").map { [_1["hreflang"], _1["href"]] }
    assert_equal [["en", "http://example.org/both"], ["pt-br", "http://example.org/both/pt-br"],
                  ["x-default", "http://example.org/both"]], alternates

    get "/english"
    assert_equal %w[en x-default], html.css("link[rel=alternate][hreflang]").map { _1["hreflang"] }
  end

  test "listings list every enabled language as an alternate" do
    get "/"

    assert_equal %w[en pt-br x-default], html.css("link[rel=alternate][hreflang]").map { _1["hreflang"] }
  end

  test "every page links its language's feed" do
    get "/pt-br"

    feed = html.at_css("link[rel=alternate][type='application/atom+xml']")
    assert_equal "http://example.org/feed/pt-br", feed["href"]
  end

  # --- feeds ---

  test "the Atom feed lists the latest public posts in the language" do
    create_post(slug: "old", published_at: Time.utc(2026, 1, 1), translations: {"pt-br" => {title: "Velho", abstract: "Resumo"}})
    create_post(slug: "new", published_at: Time.utc(2026, 2, 1), translations: {"pt-br" => {title: "Novo"}})
    create_post(slug: "en-only", translations: {"en" => {}})
    create_post(slug: "draft", translations: {"pt-br" => {published: false}})
    create_post(slug: "later", published_at: Time.now.utc + 3600, translations: {"pt-br" => {}})

    get "/feed/pt-br"

    assert_equal 200, last_response.status
    assert_match %r{\Aapplication/atom\+xml}, last_response.content_type
    ns = {"a" => "http://www.w3.org/2005/Atom"}
    assert_equal "pt-br", xml.root["xml:lang"]
    assert_equal %w[Novo Velho], xml.xpath("//a:entry/a:title", ns).map(&:text)
    entry = xml.at_xpath("//a:entry[a:title='Velho']", ns)
    assert_equal "http://example.org/old/pt-br", entry.at_xpath("a:link", ns)["href"]
    assert_equal "Resumo", entry.at_xpath("a:summary", ns).text
    assert_equal "2026-01-01T00:00:00Z", entry.at_xpath("a:published", ns).text
    assert_equal "http://example.org/feed/pt-br", xml.at_xpath("/a:feed/a:link[@rel='self']", ns)["href"]
  end

  test "feed text is escaped" do
    create_post(slug: "x", translations: {"en" => {title: "<b>A & B</b>"}})

    get "/feed"

    ns = {"a" => "http://www.w3.org/2005/Atom"}
    assert_equal "<b>A & B</b>", xml.at_xpath("//a:entry/a:title", ns).text
  end

  # --- sitemap and robots ---

  test "the sitemap lists public posts and pages in every language with alternates" do
    create_post(slug: "both", translations: {"en" => {}, "pt-br" => {}})
    create_post(slug: "draft", translations: {"en" => {published: false}})
    create_page(slug: "about", translations: {"en" => {}})

    get "/sitemap.xml"

    assert_equal 200, last_response.status
    ns = {"s" => "http://www.sitemaps.org/schemas/sitemap/0.9", "x" => "http://www.w3.org/1999/xhtml"}
    locs = xml.xpath("//s:url/s:loc", ns).map(&:text)
    %w[http://example.org/ http://example.org/pt-br http://example.org/both http://example.org/both/pt-br
       http://example.org/about].each { assert_includes locs, _1 }
    refute locs.any? { _1.include?("draft") }
    both = xml.at_xpath("//s:url[s:loc='http://example.org/both']", ns)
    assert_equal %w[en pt-br], both.xpath("x:link", ns).map { _1["hreflang"] }
  end

  test "robots.txt allows the site, disallows the admin and points to the sitemap" do
    get "/robots.txt", {}, {"SCRIPT_NAME" => "/blog"}

    assert_equal 200, last_response.status
    body = last_response.body
    assert_includes body, "Disallow: /blog/admin"
    assert_includes body, "Sitemap: http://example.org/blog/sitemap.xml"
  end
end
