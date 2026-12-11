# frozen_string_literal: true

require "test_helper"

# Drives the admin Languages list
# (docs/user-stories/v0.1.0/02-site-settings.md, LANGUAGES) in a real
# browser: reordering by drag and by keyboard, toggling languages on and
# off with their switches, saving.
class LanguagesOrderFeatureTest < FeatureTest
  setup do
    create_language("en", name: "English")
    create_language("pt-br", name: "Português", position: 1)
    create_language("de", name: "Deutsch", enabled: false, position: 2)
    sign_in_as_admin
    visit "/admin/settings/languages"
  end

  def languages = Hanami.app["repos.language_repo"].all

  # Language names in the order the page shows them.
  def shown_order = all("[data-reorder-item]").map { _1["data-label"] }

  def row(name) = find("[data-reorder-item][data-label='#{name}']")

  test "reorders by drag and by keyboard, toggles languages, and saves" do
    assert_no_selector "input[type=number][name^=languages]", visible: true
    assert_equal %w[English Português Deutsch], shown_order

    row("Deutsch").find("[data-drag-handle]").drag_to(row("English"), x: 20, y: 2, offset: :top, steps: 8)
    assert_equal %w[Deutsch English Português], shown_order
    assert_selector "[role=status]", text: "Deutsch moved to position 1 of 3."

    button = row("Português").find("button[data-move=up]")
    page.execute_script("arguments[0].focus()", button)
    page.driver.browser.keyboard.type(:enter)
    assert_equal %w[Deutsch Português English], shown_order
    assert_selector "[role=status]", text: "Português moved to position 2 of 3."

    # Deutsch on by keyboard (Space), Português off by click.
    deutsch = row("Deutsch").find("input[role=switch]")
    page.execute_script("arguments[0].focus()", deutsch)
    page.driver.browser.keyboard.type(:space)
    assert deutsch.checked?
    row("Português").find("input[role=switch]").click
    refute row("Português").find("input[role=switch]").checked?

    assert_accessible
    click_button "Save languages"
    assert_selector ".notice", text: "Saved.", wait: 5

    assert_equal [["de", true], ["pt-br", false], ["en", true]], languages.map { [_1.code, _1.enabled] }
  end
end
