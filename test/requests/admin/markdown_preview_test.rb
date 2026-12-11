# frozen_string_literal: true

require "test_helper"

# The body editor's Preview tab (docs/user-stories/v0.1.0/03-writing-posts.md):
# Markdown rendered exactly as the public page would render it.
class AdminMarkdownPreviewTest < AdminRequestTest
  setup do
    Hanami.app["repos.settings_repo"].update(image_hosts: ["img.example"])
    sign_in_as_admin
  end

  def preview(markdown, csrf: csrf_token)
    admin_get "/admin/posts/new"
    admin_post "/admin/markdown-preview", "_csrf" => csrf, "markdown" => markdown
  end

  test "renders Markdown as an HTML fragment" do
    preview("Some *text*.\n\n```ruby\nputs 1\n```")

    assert_equal 200, last_response.status
    assert_match %r{\Atext/html}, last_response.headers["content-type"]
    assert_includes last_response.body, "<p>Some <em>text</em>.</p>"
    assert_includes last_response.body, "<pre", "code is highlighted as on the public page"
    refute_includes last_response.body, "<html", "a fragment, not a page"
  end

  test "sanitizes like the public page" do
    preview("<script>alert(1)</script>\n\n[x](javascript:alert(1))")

    refute_includes last_response.body, "<script"
    refute_includes last_response.body, "javascript:"
  end

  test "refuses a request without the CSRF token" do
    preview("Hi", csrf: "forged")

    assert_equal 403, last_response.status
  end
end
