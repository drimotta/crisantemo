# frozen_string_literal: true

require "test_helper"

# Drives docs/user-stories/v0.1.0/05-reading.md end to end: language in the
# URL, the index, and the post page.
class ReadingTest < RequestTest
  setup do
    create_language("en", name: "English", position: 0)
    create_language("pt-br", name: "Português", position: 1)
    create_language("de", name: "Deutsch", enabled: false, position: 2)
  end

  # --- index ---

  test "index lists English posts with title, date, tags and excerpt" do
    create_post(slug: "hello", published_at: Time.utc(2026, 3, 14),
                translations: {"en" => {title: "Hello", body: "# H\n\nFirst *para*.\n\nSecond."}},
                tags: [{slug: "ruby", names: {"en" => "Ruby"}}])

    get "/"

    assert_equal 200, last_response.status
    assert_equal "en", html.at_css("html")["lang"]
    entry = html.at_css("main article")
    assert_equal "/hello", entry.at_css("h2 a")["href"]
    assert_equal "Hello", entry.at_css("h2 a").text
    assert_equal "2026-03-14", entry.at_css("time")["datetime"]
    assert_equal "March 14, 2026", entry.at_css("time").text
    assert_equal "/tags/ruby", entry.at_css("a[rel=tag]")["href"]
    assert_includes entry.text, "First para."
    refute_includes entry.text, "Second."
  end

  test "index lists posts in the language from the URL, with links in that language" do
    create_post(slug: "ola", published_at: Time.utc(2026, 3, 14),
                translations: {"en" => {title: "Hello"}, "pt-br" => {title: "Olá", abstract: "Resumo"}})
    create_post(slug: "english-only")

    get "/pt-br"

    assert_equal "pt-br", html.at_css("html")["lang"]
    assert_equal [["/ola/pt-br", "Olá"]], html.css("main article h2 a").map { [_1["href"], _1.text] }
    assert_includes html.at_css("main article").text, "Resumo"
    assert_equal "14 de março de 2026", html.at_css("main article time").text
  end

  test "index paginates with ?page=N and answers 404 past the last page" do
    11.times { |i| create_post(slug: "p#{i}", published_at: Time.utc(2026, 1, i + 1)) }

    get "/"
    assert_equal 10, html.css("main article").size
    assert_equal "/?page=2", html.at_css("a[rel=next]")["href"]

    get "/pt-br?page=1"
    assert_equal 200, last_response.status

    get "/?page=2"
    assert_equal ["Title en"], html.css("main article h2 a").map(&:text)
    assert_equal "/", html.at_css("a[rel=prev]")["href"]

    %w[3 0 -1 abc].each do |page|
      get "/?page=#{page}"
      assert_equal 404, last_response.status, "page=#{page}"
    end
  end

  test "index builds links under the mount path set by the HTTP server" do
    create_post(slug: "hello")

    get "/", {}, {"SCRIPT_NAME" => "/blog"}

    assert_equal "/blog/hello", html.at_css("main article h2 a")["href"]
  end

  # --- post page ---

  test "post shows title, date, tags, lead and rendered body, but not the abstract" do
    create_post(slug: "hello", published_at: Time.utc(2026, 3, 14),
                translations: {"en" => {title: "Hello", abstract: "Summary", lead: "The lead.",
                                        body: "Some **bold** text.\n\n<script>alert(1)</script>"}},
                tags: [{slug: "ruby", names: {"en" => "Ruby"}}])

    get "/hello"

    assert_equal 200, last_response.status
    article = html.at_css("main article")
    assert_equal "Hello", article.at_css("h1").text
    assert_equal "March 14, 2026", article.at_css("time").text
    assert_equal "Ruby", article.at_css("a[rel=tag]").text
    assert_includes article.text, "The lead."
    assert_includes article.inner_html, "<strong>bold</strong>"
    # The abstract feeds the meta description, but is never shown on the page.
    refute_includes html.at_css("main").text, "Summary"
    refute_includes last_response.body, "<script>alert"
  end

  test "post opens with its image, sized, with the alt text in the language shown" do
    create_post(slug: "hello", image_data: stored_image_data(width: 6, height: 4),
                translations: {"en" => {image_alt: "A white chrysanthemum"},
                               "pt-br" => {image_alt: "Um crisântemo branco"}})

    get "/hello/pt-br"

    image = html.at_css("main article figure.post-image img")
    assert_match %r{\A/uploads/store/\h+\.png\z}, image["src"]
    assert_equal "Um crisântemo branco", image["alt"]
    assert_equal %w[6 4], [image["width"], image["height"]], "reserves its space while loading"
  end

  test "the app serves stored images, under the mount path too, and nothing else from the folder" do
    create_post(slug: "hello", image_data: stored_image_data, translations: {"en" => {image_alt: "A flower"}})
    get "/hello", {}, {"SCRIPT_NAME" => "/blog"}
    src = html.at_css("main article figure.post-image img")["src"]
    assert src.start_with?("/blog/uploads/store/"), src

    get src.delete_prefix("/blog")
    assert_equal 200, last_response.status
    assert_equal "image/png", last_response.headers["content-type"]
    assert_includes last_response.headers["cache-control"], "immutable"

    get "/uploads/cache/anything.png"
    assert_equal 404, last_response.status
    get "/uploads/store/../../etc/passwd"
    assert_equal 404, last_response.status
  end

  test "listings show each post's image without repeating its alt text" do
    create_post(slug: "hello", image_data: stored_image_data, translations: {"en" => {image_alt: "A white chrysanthemum"}})

    get "/"

    image = html.at_css("main article img")
    assert_match %r{\A/uploads/store/}, image["src"]
    # The card's title already names the post; the image is decoration there.
    assert_equal "", image["alt"]
  end

  # Where each selector's first match falls in document order inside
  # `scope`, to check what comes before what.
  def order_of(scope, *selectors)
    doc = html
    nodes = doc.css("#{scope} *").to_a
    selectors.map { |selector| nodes.index(doc.at_css("#{scope} #{selector}")) or flunk "#{selector} missing" }
  end

  test "the post's image sits between the title and date and the lead" do
    create_post(slug: "hello", image_data: stored_image_data,
                translations: {"en" => {title: "Hello", lead: "A lead.", image_alt: "A flower"}})

    get "/hello"

    positions = order_of("main article", "h1", ".meta", "figure.post-image", ".lead")
    assert_equal positions.sort, positions
  end

  test "a card's image sits between the title and date and the abstract" do
    create_post(slug: "hello", image_data: stored_image_data,
                translations: {"en" => {abstract: "An abstract.", image_alt: "A flower"}})

    get "/"

    positions = order_of("main article", "h2", ".meta", "img", ".summary")
    assert_equal positions.sort, positions
  end

  test "posts without an image render nothing in its place" do
    create_post(slug: "old", translations: {"en" => {abstract: "An abstract."}})

    get "/old"
    assert_equal 200, last_response.status
    assert_nil html.at_css("main figure, main img")

    get "/"
    assert_nil html.at_css("main article img, main article figure, main article .cover")
  end

  test "post uses its title in the page title" do
    create_post(slug: "hello", translations: {"en" => {title: "Hello & bye"}})

    get "/hello"

    assert html.at_css("title").text.start_with?("Hello & bye")
  end

  test "post shows the edit note after a non-minor edit" do
    create_post(slug: "hello", published_at: Time.utc(2026, 1, 1),
                translations: {"en" => {edits: [{published_at: Time.utc(2026, 2, 3)}]}})

    get "/hello"

    assert_equal "2026-02-03", html.at_css("main article .edited time")["datetime"]
    assert_includes html.at_css("main article .edited").text, "February 3, 2026"
  end

  test "post has no edit note otherwise" do
    create_post(slug: "hello")

    get "/hello"

    assert_nil html.at_css(".edited")
  end

  test "post falls back to English with a notice and an English canonical URL" do
    create_post(slug: "hello", translations: {"en" => {title: "Hello"}})

    get "/hello/pt-br"

    assert_equal 200, last_response.status
    assert_equal "pt-br", html.at_css("html")["lang"]
    assert_equal "en", html.at_css("main article")["lang"]
    assert_equal "Hello", html.at_css("main article h1").text
    assert_includes html.at_css(".notice").text, "Português"
    assert_equal "http://example.org/hello", html.at_css("link[rel=canonical]")["href"]
  end

  test "with another default language, bare URLs read in it and English takes its suffix" do
    make_default_language("pt-br")
    create_post(slug: "hello", translations: {"en" => {title: "Hello"}, "pt-br" => {title: "Olá"}})

    get "/hello"
    assert_equal "pt-br", html.at_css("html")["lang"]
    assert_equal "Olá", html.at_css("main article h1").text
    assert_equal "http://example.org/hello", html.at_css("link[rel=canonical]")["href"]
    assert_equal "http://example.org/hello", html.at_css("link[hreflang=x-default]")["href"]
    assert_equal "http://example.org/hello/en", html.at_css("link[rel=alternate][hreflang=en]")["href"]

    get "/hello/en"
    assert_equal "Hello", html.at_css("main article h1").text
    assert_equal "/en", html.at_css("a.site-title")["href"]
    assert_equal "/hello/en", html.at_css("[data-component=languages] a[hreflang=en]")["href"]
    assert_equal "/hello", html.at_css("[data-component=languages] a[hreflang=pt-br]")["href"]
  end

  test "a missing translation falls back to the default language" do
    make_default_language("pt-br")
    create_post(slug: "hello", translations: {"en" => {title: "Hello"}, "pt-br" => {title: "Olá"}})
    create_language("it", name: "Italiano", position: 3)

    get "/hello/it"
    assert_equal "Olá", html.at_css("main article h1").text
    assert_equal "http://example.org/hello", html.at_css("link[rel=canonical]")["href"]
  end

  test "posts written before the default changed still show, in their original language" do
    create_post(slug: "hello", translations: {"en" => {title: "Hello"}})
    make_default_language("pt-br")

    get "/hello"
    assert_equal 200, last_response.status
    assert_equal "Hello", html.at_css("main article h1").text
    assert_equal "en", html.at_css("main article")["lang"]
    assert_equal "http://example.org/hello/en", html.at_css("link[rel=canonical]")["href"]
  end

  test "post points the canonical URL at itself when the translation exists" do
    create_post(slug: "hello", translations: {"en" => {}, "pt-br" => {}})

    get "/hello/pt-br"

    assert_nil html.at_css(".notice")
    assert_equal "http://example.org/hello/pt-br", html.at_css("link[rel=canonical]")["href"]
  end

  test "post answers 404 for drafts, deleted, scheduled and unknown posts" do
    create_post(slug: "draft", translations: {"en" => {published: false}})
    create_post(slug: "deleted", deleted_at: Time.utc(2026, 1, 2))
    create_post(slug: "scheduled", published_at: Time.now.utc + 3600)

    %w[/draft /deleted /scheduled /missing /hello/de].each do |path|
      get path
      assert_equal 404, last_response.status, path
    end
  end

  test "post redirects old slugs to the current one, keeping the language" do
    create_post(slug: "current", old_slugs: %w[old], translations: {"en" => {}, "pt-br" => {}})

    get "/old/pt-br", {}, {"SCRIPT_NAME" => "/blog"}

    assert_equal 301, last_response.status
    assert_equal "/blog/current/pt-br", last_response.headers["location"]
  end

  test "post redirects the /en suffix to the bare URL" do
    create_post(slug: "hello")

    get "/hello/en"

    assert_equal 301, last_response.status
    assert_equal "/hello", last_response.headers["location"]
  end
end
