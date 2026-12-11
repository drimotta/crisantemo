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

  test "reorders by drag and by keyboard, toggles languages, and saves" do
    assert_no_selector "input[type=number][name^=languages]", visible: true
    assert_equal %w[English Português Deutsch], shown_order

    drag_above("Deutsch", "English")
    assert_equal %w[Deutsch English Português], shown_order
    assert_selector "[role=status]", text: "Deutsch moved to position 1 of 3."

    press(reorder_item("Português").find("button[data-move=up]"), :enter)
    assert_equal %w[Deutsch Português English], shown_order
    assert_selector "[role=status]", text: "Português moved to position 2 of 3."

    # Deutsch on by keyboard (Space), Português off by click.
    deutsch = reorder_item("Deutsch").find("input[role=switch]")
    press(deutsch, :space)
    assert deutsch.checked?
    reorder_item("Português").find("input[role=switch]").click
    refute reorder_item("Português").find("input[role=switch]").checked?

    assert_accessible
    click_button "Save languages"
    assert_selector ".notice", text: "Saved.", wait: 5

    assert_equal [["de", true], ["pt-br", false], ["en", true]], languages.map { [_1.code, _1.enabled] }
  end
end
