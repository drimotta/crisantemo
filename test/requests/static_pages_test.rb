# frozen_string_literal: true

require "test_helper"

# Drives docs/user-stories/v0.1.0/04-static-pages.md (READING STATIC PAGES).
class StaticPagesTest < RequestTest
  setup do
    create_language("en", name: "English")
    create_language("pt-br", name: "Português", position: 1)
  end

  test "shows title, lead and body, without date or tags" do
    create_page(slug: "about", translations: {"en" => {title: "About", lead: "Who.", body: "I *write*."}})

    get "/about"

    assert_equal 200, last_response.status
    article = html.at_css("main article")
    assert_equal "About", article.at_css("h1").text
    assert_includes article.text, "Who."
    assert_includes article.inner_html, "<em>write</em>"
    assert_nil article.at_css("time")
    assert_nil article.at_css("a[rel=tag]")
    assert html.at_css("title").text.start_with?("About")
  end

  test "shows the requested translation" do
    create_page(slug: "about", translations: {"en" => {title: "About"}, "pt-br" => {title: "Sobre"}})

    get "/about/pt-br"

    assert_equal "Sobre", html.at_css("main article h1").text
    assert_nil html.at_css(".notice")
  end

  test "falls back to English with a notice" do
    create_page(slug: "about", translations: {"en" => {title: "About"}})

    get "/about/pt-br"

    assert_equal "en", html.at_css("main article")["lang"]
    assert_includes html.at_css(".notice").text, "Português"
    assert_equal "http://example.org/about", html.at_css("link[rel=canonical]")["href"]
  end

  test "answers 404 when the page is soft-deleted" do
    create_page(slug: "gone", deleted_at: Time.utc(2026, 1, 1))

    get "/gone"

    assert_equal 404, last_response.status
  end

  test "keeps serving posts at their slugs" do
    create_page(slug: "about")
    create_post(slug: "hello", translations: {"en" => {title: "Hello"}})

    get "/hello"

    assert_equal "Hello", html.at_css("main article h1").text
  end
end
