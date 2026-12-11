# frozen_string_literal: true

require "test_helper"

# Drives the sidebar component selector on the admin Settings page
# (docs/user-stories/v0.1.0/02-site-settings.md) in a real browser:
# reordering by drag and by keyboard, toggling visibility, saving.
class SidebarOrderFeatureTest < FeatureTest
  setup do
    create_language("en", name: "English")
    sign_in_as_admin
    visit "/admin/settings"
  end


  def stored = Hanami.app["repos.settings_repo"].site.sidebar_components.map { [_1.key, _1.visible] }


  test "with scripts, the numbers give way to a drag handle and move buttons" do
    assert_selector "[data-sidebar-row] [data-drag-handle]", count: 5
    assert_no_selector "input[type=number][name^=sidebar]", visible: true
    assert_selector "button", text: "Move Search up", visible: true
  end

  test "reorders by drag and by keyboard, toggles visibility, and saves" do
    assert_equal %w[Languages Links Months Tags Search], shown_order

    # Drag Search's handle to the top edge of the first row.
    drag_above("Search", "Languages")
    assert_equal %w[Search Languages Links Months Tags], shown_order
    assert_selector "#sidebar-order-status", text: "Search moved to position 1 of 5."

    # Keyboard: focus Tags' Move up button and press Enter twice.
    press(reorder_item("Tags").find("button[data-move=up]"), :enter, times: 2)
    assert_equal %w[Search Languages Tags Links Months], shown_order
    assert_selector "#sidebar-order-status", text: "Tags moved to position 3 of 5."
    assert page.evaluate_script("document.activeElement.closest('[data-sidebar-row]').dataset.sidebarRow == 'tags'"),
           "focus stays with the moved component"

    # Toggle the Months switch off with the keyboard (Space), Links by click.
    months = reorder_item("Months").find("input[role=switch]")
    press(months, :space)
    refute months.checked?
    reorder_item("Links").find("input[role=switch]").click
    refute reorder_item("Links").find("input[role=switch]").checked?

    assert_accessible
    click_button "Save settings"
    assert_selector ".notice", text: "Saved.", wait: 5

    assert_equal [["search", true], ["languages", true], ["tags", true], ["links", false], ["months", false]], stored
  end
end
