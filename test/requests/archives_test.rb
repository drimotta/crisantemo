# frozen_string_literal: true

require "test_helper"

# Drives docs/user-stories/v0.1.0/05-reading.md (ARCHIVES).
class ArchivesTest < RequestTest
  setup do
    create_language("en", name: "English")
    create_language("pt-br", name: "Português", position: 1)
  end

  def titles = html.css("main article h2 a").map(&:text)

  test "month archive lists that month's posts under a localized heading" do
    create_post(slug: "march", published_at: Time.utc(2026, 3, 10),
                translations: {"en" => {title: "March"}, "pt-br" => {title: "Março"}})
    create_post(slug: "april", published_at: Time.utc(2026, 4, 1))

    get "/archive/2026/03"
    assert_equal 200, last_response.status
    assert_equal %w[March], titles
    assert_equal "March 2026", html.at_css("main h1").text

    get "/archive/2026/03/pt-br"
    assert_equal %w[Março], titles
    assert_equal "março de 2026", html.at_css("main h1").text
    assert_equal "http://example.org/archive/2026/03/pt-br", html.at_css("link[rel=canonical]")["href"]
  end

  test "month archive paginates like the index" do
    11.times { |i| create_post(slug: "p#{i}", published_at: Time.utc(2026, 3, i + 1)) }

    get "/archive/2026/03"
    assert_equal "/archive/2026/03?page=2", html.at_css("a[rel=next]")["href"]

    get "/archive/2026/03?page=2"
    assert_equal 1, titles.size
  end

  test "month archive answers 404 for invalid or empty months" do
    create_post(slug: "march", published_at: Time.utc(2026, 3, 10))

    %w[/archive/2026/13 /archive/2026/3 /archive/26/03 /archive/2026/02 /archive/2026/03?page=2].each do |path|
      get path
      assert_equal 404, last_response.status, path
    end
  end

  test "tag archive lists the tag's posts under its name in the current language" do
    create_post(slug: "a", translations: {"en" => {title: "A"}, "pt-br" => {title: "A pt"}},
                tags: [{slug: "ruby", names: {"en" => "Ruby", "pt-br" => "Rubi"}}])
    create_post(slug: "b", translations: {"en" => {title: "B"}})

    get "/tags/ruby"
    assert_equal %w[A], titles
    assert_equal "Ruby", html.at_css("main h1").text

    get "/tags/ruby/pt-br"
    assert_equal ["A pt"], titles
    assert_equal "Rubi", html.at_css("main h1").text
  end

  test "tag archive answers 404 for unknown tags and tags with no public posts in the language" do
    create_post(slug: "a", translations: {"en" => {}}, tags: %w[ruby])

    %w[/tags/missing /tags/ruby/pt-br].each do |path|
      get path
      assert_equal 404, last_response.status, path
    end
  end
end
