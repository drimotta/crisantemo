# frozen_string_literal: true

require "test_helper"

# The admin dashboard and navigation.
class AdminDashboardTest < AdminRequestTest
  setup { sign_in_as_admin }

  def stat(label) = html.css(".stat").find { _1.at_css(".stat-label").text.strip == label }&.at_css(".stat-value")&.text&.strip

  test "shows counts as stat tiles" do
    create_post(slug: "live", published_at: Time.utc(2026, 1, 1))
    create_post(slug: "draft", translations: {"en" => {published: false}})

    admin_get "/admin"

    assert_equal "1", stat("Published")
    assert_equal "1", stat("Drafts")
    assert_equal "0", stat("Scheduled")
    assert_equal "1", stat("Users")
  end

  test "lists recent posts with their states and offers quick actions" do
    create_post(slug: "live", published_at: Time.utc(2026, 1, 1), translations: {"en" => {title: "Live one"}})

    admin_get "/admin"

    row = html.at_css("main table tbody tr")
    assert_includes row.text, "Live one"
    assert row.at_css(".badge"), "states are shown as badges"
    assert html.at_css("main a[href='/admin/posts/new']")
    assert html.at_css("main a[href='/admin/pages/new']")
  end

  test "marks the current section in the navigation" do
    admin_get "/admin/posts"
    assert_equal "/admin/posts", html.at_css("nav[aria-label=Admin] a[aria-current=page]")["href"]

    admin_get "/admin/posts/new"
    assert_equal "/admin/posts", html.at_css("nav[aria-label=Admin] a[aria-current=page]")["href"]

    admin_get "/admin/settings/languages"
    assert_equal "/admin/settings", html.at_css("nav[aria-label=Admin] a[aria-current=page]")["href"]

    admin_get "/admin"
    assert_equal "/admin", html.at_css("nav[aria-label=Admin] a[aria-current=page]")["href"]
  end

  test "shows the signed-in user's initials and name in the top bar" do
    admin_get "/admin"

    user = html.at_css("header .user")
    assert_includes user.text, "Ada"
    assert_equal "A", user.at_css(".avatar").text.strip
  end
end
