# frozen_string_literal: true

require "test_helper"

# Drives docs/user-stories/v0.1.0/06-layout-and-accessibility.md in a real
# browser: the collapsible sidebar, the theme toggle, and WCAG 2.2 AA checks.
class LayoutFeatureTest < FeatureTest
  setup do
    create_language("en", name: "English")
    create_language("pt-br", name: "Português", position: 1)
    create_post(slug: "hello", published_at: Time.utc(2026, 3, 14),
                translations: {"en" => {title: "Hello", lead: "A lead.", body: "Some *text*.\n\n```ruby\nputs 1\n```"},
                               "pt-br" => {title: "Olá"}},
                tags: [{slug: "ruby", names: {"en" => "Ruby"}}])
  end

  def theme = page.evaluate_script("document.documentElement.dataset.theme || null")

  test "wide screens show the sidebar beside the content, without a toggle" do
    visit "/"

    assert_selector "aside#sidebar", visible: true
    assert_no_selector ".sidebar-toggle", visible: true
  end

  test "narrow screens collapse the sidebar into a strip that expands and closes with Esc" do
    resize_to(600)
    visit "/"

    toggle = find(".sidebar-toggle", visible: true)
    assert_equal "false", toggle["aria-expanded"]
    assert_no_selector "aside#sidebar", visible: true

    toggle.click
    assert_selector "aside#sidebar", visible: true
    assert_equal "true", toggle["aria-expanded"]

    page.driver.browser.keyboard.type(:escape)
    assert_no_selector "aside#sidebar", visible: true
    assert_equal "false", toggle["aria-expanded"]
    assert page.evaluate_script("document.activeElement.classList.contains('sidebar-toggle')"),
           "focus returns to the toggle"
  end

  test "the theme toggle switches immediately and is remembered without cookies" do
    visit "/"
    assert_nil theme

    find("button[data-theme-toggle]", visible: true).click
    first = theme
    refute_nil first

    visit "/hello"
    assert_equal first, theme, "the saved choice applies on the next page"
    assert_equal first, page.evaluate_script("localStorage.getItem('theme')")
    cookie_names = []
    page.driver.browser.cookies.each { cookie_names << _1.name }
    assert_empty cookie_names, "no cookies on the public site"
  end

  test "copy link puts the post URL on the clipboard and announces it" do
    visit "/hello"
    # Record what is copied: reading the real clipboard back hangs in
    # headless Chrome.
    page.execute_script(<<~JS)
      window.copiedText = null;
      navigator.clipboard.writeText = (text) => { window.copiedText = text; return Promise.resolve(); };
    JS

    find("button[data-copy-link]", visible: true).click

    assert_selector "#share-status", text: "Link copied."
    assert_equal "#{Capybara.current_session.server.base_url}/hello", page.evaluate_script("window.copiedText")
  end

  test "public pages meet WCAG 2.2 AA in light and dark mode" do
    ["/", "/hello", "/hello/pt-br", "/tags/ruby", "/archive/2026/03"].each do |path|
      visit path
      assert_accessible

      page.execute_script("document.documentElement.dataset.theme = 'dark'")
      assert_accessible
      page.execute_script("delete document.documentElement.dataset.theme")
    end
  end
end
