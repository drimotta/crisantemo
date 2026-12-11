# frozen_string_literal: true

require "test_helper"

# Drives the sidebar component selector on the admin Settings page
# (docs/user-stories/v0.1.0/02-site-settings.md) in a real browser:
# reordering by drag and by keyboard, toggling visibility, saving.
class SidebarOrderFeatureTest < FeatureTest
  PASSWORD = "a long passphrase"

  setup do
    create_language("en", name: "English")
    Hanami.app["auth.users"].create(display_name: "Ada", email: "ada@example.com", password: PASSWORD)
    visit "/admin/sign-in"
    fill_in "Email", with: "ada@example.com"
    fill_in "Password", with: PASSWORD
    click_button "Sign in"
    assert_text "Dashboard"
    visit "/admin/settings"
  end

  # Component keys in the order the page shows them.
  def shown_order = all("[data-sidebar-row]").map { _1["data-sidebar-row"] }

  def stored = Hanami.app["repos.settings_repo"].site.sidebar_components.map { [_1.key, _1.visible] }

  def row(key) = find("[data-sidebar-row='#{key}']")

  test "with scripts, the numbers give way to a drag handle and move buttons" do
    assert_selector "[data-sidebar-row] [data-drag-handle]", count: 5
    assert_no_selector "input[type=number][name^=sidebar]", visible: true
    assert_selector "button", text: "Move Search up", visible: true
  end

  test "reorders by drag and by keyboard, toggles visibility, and saves" do
    assert_equal %w[languages links months tags search], shown_order

    # Drag Search's handle to the top edge of the first row.
    row("search").find("[data-drag-handle]").drag_to(row("languages"), x: 20, y: 2, offset: :top, steps: 8)
    assert_equal %w[search languages links months tags], shown_order
    assert_selector "#sidebar-order-status", text: "Search moved to position 1 of 5."

    # Keyboard: focus Tags' Move up button and press Enter twice.
    button = row("tags").find("button[data-move=up]")
    page.execute_script("arguments[0].focus()", button)
    2.times { page.driver.browser.keyboard.type(:enter) }
    assert_equal %w[search languages tags links months], shown_order
    assert_selector "#sidebar-order-status", text: "Tags moved to position 3 of 5."
    assert page.evaluate_script("document.activeElement.closest('[data-sidebar-row]').dataset.sidebarRow == 'tags'"),
           "focus stays with the moved component"

    # Toggle the Months switch off with the keyboard (Space), Links by click.
    months = row("months").find("input[role=switch]")
    page.execute_script("arguments[0].focus()", months)
    page.driver.browser.keyboard.type(:space)
    refute months.checked?
    row("links").find("input[role=switch]").click
    refute row("links").find("input[role=switch]").checked?

    assert_accessible
    click_button "Save settings"
    assert_selector ".notice", text: "Saved.", wait: 5

    assert_equal [["search", true], ["languages", true], ["tags", true], ["links", false], ["months", false]], stored
  end
end
