# frozen_string_literal: true

require "test_helper"

# Drives docs/user-stories/v0.1.0/03-writing-posts.md (TAGS) through the
# admin UI, and the public redirect of merged tags.
class AdminTagsTest < AdminRequestTest
  setup do
    create_language("pt-br", name: "Português", position: 1)
    sign_in_as_admin
  end

  def tag(slug) = Hanami.app["relations.tags"].where(slug:).one

  test "lists tags with their names and post counts" do
    create_post(slug: "a", tags: [{slug: "ruby", names: {"en" => "Ruby"}}])

    admin_get "/admin/tags"

    row = html.at_css("main table tbody tr")
    assert_includes row.text, "ruby"
    assert_includes row.text, "Ruby"
    assert_includes row.text, "1"
  end

  test "creates a tag with names in each enabled language" do
    admin_get "/admin/tags/new"
    submit_form("main form", "slug" => "ruby", "names[en]" => "Ruby", "names[pt-br]" => "Rubi")

    assert_equal 302, last_response.status
    assert_equal "Rubi", Hanami.app["repos.post_repo"].find_tag(slug: "ruby", language: "pt-br").name
  end

  test "renames a tag" do
    create_post(slug: "a", tags: [{slug: "ruby", names: {"en" => "Ruby"}}])

    admin_get "/admin/tags/#{tag("ruby")[:id]}/edit"
    submit_form("form[action='/admin/tags/#{tag("ruby")[:id]}']", "names[pt-br]" => "Rubi")

    assert_equal "Rubi", Hanami.app["repos.post_repo"].find_tag(slug: "ruby", language: "pt-br").name
  end

  test "merges a tag into another, and the old tag URL redirects" do
    create_post(slug: "a", tags: %w[rb])
    create_post(slug: "b", tags: %w[ruby])
    source = tag("rb")[:id]

    admin_get "/admin/tags/#{source}/edit"
    submit_form("form[action='/admin/tags/#{source}/merge']", "into" => tag("ruby")[:id].to_s)
    assert_nil tag("rb")

    get "https://example.org/tags/rb/pt-br"
    assert_equal 301, last_response.status
    assert_equal "/tags/ruby/pt-br", last_response.headers["location"]
  end

  test "suggests existing tag slugs as JSON for the post editor" do
    create_post(slug: "a", tags: %w[ruby ruby-on-rails crystal])

    admin_get "/admin/tags/suggestions", "q" => "rub"

    assert_equal 200, last_response.status
    assert_match %r{\Aapplication/json}, last_response.headers["content-type"]
    assert_equal %w[ruby ruby-on-rails], JSON.parse(last_response.body)
  end

  test "suggests nothing for a blank query" do
    create_post(slug: "a", tags: %w[ruby])

    admin_get "/admin/tags/suggestions"

    assert_equal [], JSON.parse(last_response.body)
  end
end
