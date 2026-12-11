# frozen_string_literal: true

require "test_helper"

# Drives docs/user-stories/v0.1.0/07-search.md.
class SearchTest < RequestTest
  setup do
    create_language("en", name: "English")
    create_language("pt-br", name: "Português", position: 1)
    Hanami.app["rate_limiter"].clear
  end

  def titles = html.css("main article h2 a").map(&:text)

  test "finds published posts in the current language by title, abstract, lead or body" do
    create_post(slug: "a", published_at: Time.utc(2026, 1, 1), translations: {"en" => {title: "Chrysanthemum care"}})
    create_post(slug: "b", published_at: Time.utc(2026, 1, 2), translations: {"en" => {title: "B", body: "On chrysanthemums."}})
    create_post(slug: "c", translations: {"en" => {title: "C", lead: "Lead about tulips"}})
    create_post(slug: "d", translations: {"pt-br" => {title: "Crisântemo"}})

    get "/search?q=tulips"
    assert_equal 200, last_response.status
    assert_equal %w[C], titles

    get "/search?q=chrysanthemum"
    assert_equal ["Chrysanthemum care"], titles

    get "/search/pt-br?q=crisantemo"
    assert_equal ["Crisântemo"], titles, "matches ignore accents"
  end

  test "never returns drafts, deleted or scheduled posts" do
    create_post(slug: "draft", translations: {"en" => {title: "secret draft", published: false}})
    create_post(slug: "deleted", deleted_at: Time.utc(2026, 1, 1), translations: {"en" => {title: "secret deleted"}})
    create_post(slug: "scheduled", published_at: Time.now.utc + 3600, translations: {"en" => {title: "secret future"}})

    get "/search?q=secret"

    assert_equal [], titles
  end

  test "searches the published version only" do
    create_post(slug: "p", published_at: Time.utc(2026, 1, 1),
                translations: {"en" => {title: "P", body: "old words", edits: [{published_at: Time.utc(2026, 2, 1), body: "new words"}]}})

    get "/search?q=old"
    assert_equal [], titles

    get "/search?q=new"
    assert_equal %w[P], titles
  end

  test "keeps the query in the search box, escaped, and says when nothing matches" do
    get "/search?q=%3Cscript%3Ealert(1)%3C/script%3E"

    assert_equal 200, last_response.status
    refute_includes last_response.body, "<script>alert(1)"
    assert_equal "<script>alert(1)</script>", html.at_css("main input[name=q]")["value"]
    assert_includes html.at_css("main").text, "No posts match"
  end

  test "searches FTS5 syntax literally instead of failing" do
    create_post(slug: "p", translations: {"en" => {title: "P", body: "near or not"}})

    ['"', "NEAR(", "a OR", "*", "(", "title:x", "^x", '" OR "'].each do |query|
      get "/search", q: query
      assert_equal 200, last_response.status, query
    end
  end

  test "paginates like the index" do
    11.times { |i| create_post(slug: "p#{i}", translations: {"en" => {title: "Match #{i}"}}) }

    get "/search?q=match"
    assert_equal 10, titles.size
    assert_equal "/search?q=match&page=2", html.at_css("a[rel=next]")["href"]

    get "/search?q=match&page=2"
    assert_equal 1, titles.size
  end

  test "shows an empty form without a query" do
    get "/search"

    assert_equal 200, last_response.status
    assert html.at_css("main form[role=search] input[name=q]")
    assert_empty titles
  end

  test "refuses too many searches from one address with 429" do
    30.times { get "/search?q=x" }
    assert_equal 200, last_response.status

    get "/search?q=x"
    assert_equal 429, last_response.status
  end
end
