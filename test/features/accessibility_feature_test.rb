# frozen_string_literal: true

require "test_helper"

# docs/user-stories/v0.1.0/06-layout-and-accessibility.md requires WCAG 2.2
# AA: every page template, public and admin, is checked with axe-core, the
# public ones in both themes.
class AccessibilityFeatureTest < FeatureTest
  PASSWORD = "a long passphrase"

  setup do
    create_language("en", name: "English")
    create_language("pt-br", name: "Português", position: 1)
    create_post(slug: "hello", published_at: Time.utc(2026, 3, 14), image_data: stored_image_data,
                translations: {"en" => {title: "Hello", image_alt: "A red square", lead: "A lead.",
                                        body: "Some *text*.\n\n| a | b |\n|---|---|\n| 1 | 2 |"}},
                tags: [{slug: "ruby", names: {"en" => "Ruby"}}])
    create_page(slug: "about", translations: {"en" => {title: "About", body: "Me."}})
    Hanami.app["auth.users"].create(display_name: "Ada", email: "ada@example.com", password: PASSWORD)
  end

  def check_both_themes
    assert_accessible
    page.execute_script("document.documentElement.dataset.theme = 'dark'")
    assert_accessible
  end

  test "search, static and error pages are accessible" do
    ["/search?q=hello", "/search?q=nothing", "/about", "/missing-page", "/hello/pt-br"].each do |path|
      visit path
      check_both_themes
    end
  end

  test "the narrow-screen layout is accessible with the sidebar open" do
    resize_to(600)
    visit "/"
    find(".sidebar-toggle").click
    check_both_themes
  end

  test "admin pages are accessible in light and dark mode" do
    visit "/admin/sign-in"
    check_both_themes
    fill_in "Email", with: "ada@example.com"
    fill_in "Password", with: PASSWORD
    click_button "Sign in"
    assert_text "Dashboard"

    post_id = Hanami.app["relations.posts"].to_a.first[:id]
    page_id = Hanami.app["relations.pages"].to_a.first[:id]
    tag_id = Hanami.app["relations.tags"].to_a.first[:id]
    ["/admin", "/admin/posts", "/admin/posts/new", "/admin/posts/#{post_id}", "/admin/posts/#{post_id}/en",
     "/admin/pages", "/admin/pages/new", "/admin/pages/#{page_id}", "/admin/pages/#{page_id}/en",
     "/admin/tags", "/admin/tags/new", "/admin/tags/#{tag_id}/edit",
     "/admin/settings", "/admin/settings/languages", "/admin/settings/links/footer",
     "/admin/users", "/admin/users/new"].each do |path|
      visit path
      check_both_themes
    end
  end
end
