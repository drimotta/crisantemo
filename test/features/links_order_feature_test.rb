# frozen_string_literal: true

require "test_helper"

# Drives the sidebar and footer links editors
# (docs/user-stories/v0.1.0/02-site-settings.md) in a real browser:
# reordering saved links by drag and by keyboard, then saving.
class LinksOrderFeatureTest < FeatureTest
  PASSWORD = "a long passphrase"

  setup do
    create_language("en", name: "English")
    page_id = create_page(slug: "about", translations: {"en" => {title: "About"}})
    %w[sidebar footer].each do |area|
      link_repo.replace(area:, links: [
        {page_id:},
        {url: "https://bsky.app/profile/me", labels: {"en" => "Bluesky"}},
        {url: "https://mastodon.social/@me", labels: {"en" => "Mastodon"}}
      ])
    end
    Hanami.app["auth.users"].create(display_name: "Ada", email: "ada@example.com", password: PASSWORD)
    visit "/admin/sign-in"
    fill_in "Email", with: "ada@example.com"
    fill_in "Password", with: PASSWORD
    click_button "Sign in"
    assert_text "Dashboard"
  end

  def link_repo = Hanami.app["repos.link_repo"]

  def stored(area) = link_repo.for_area(area, language: "en").map(&:label)

  # Link labels in the order the page shows them.
  def shown_order = all("[data-reorder-item]").map { _1["data-label"] }

  def item(label) = find("[data-reorder-item][data-label='#{label}']")

  %w[sidebar footer].each do |area|
    test "reorders #{area} links by drag and by keyboard, and saves" do
      visit "/admin/settings/links/#{area}"
      assert_no_selector "[data-reorder] input[type=number]", visible: true
      assert_equal %w[About Bluesky Mastodon], shown_order

      item("Mastodon").find("[data-drag-handle]").drag_to(item("About"), x: 20, y: 2, offset: :top, steps: 8)
      assert_equal %w[Mastodon About Bluesky], shown_order
      assert_selector "[role=status]", text: "Mastodon moved to position 1 of 3."
      assert_equal "Link 1", item("Mastodon").find("legend").text, "legends follow the new order"

      button = item("Bluesky").find("button[data-move=up]")
      page.execute_script("arguments[0].focus()", button)
      page.driver.browser.keyboard.type(:enter)
      assert_equal %w[Mastodon Bluesky About], shown_order
      assert_selector "[role=status]", text: "Bluesky moved to position 2 of 3."
      assert page.evaluate_script("document.activeElement.closest('[data-reorder-item]').dataset.label == 'Bluesky'"),
             "focus stays with the moved link"

      assert_accessible
      click_button "Save links"
      assert_selector ".notice", text: "Saved.", wait: 5
      assert_equal %w[Mastodon Bluesky About], stored(area)
    end
  end
end
