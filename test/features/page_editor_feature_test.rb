# frozen_string_literal: true

require "test_helper"

# Drives the static page editor's scripted fields
# (docs/user-stories/v0.1.0/04-static-pages.md) in a real browser: the
# same single-line lead and Edit / Preview body as the post editor
# (post_editor_feature_test.rb), and the page saved from them.
class PageEditorFeatureTest < FeatureTest
  setup do
    create_language("en", name: "English")
    sign_in_as_admin
    visit "/admin/pages/new"
  end

  test "writes a page with a one-line lead and a previewed body" do
    fill_in "Title", with: "About"
    fill_in "Slug", with: "about"
    find("#field-lead").send_keys("Who", :enter, "I am")
    find("#field-body").send_keys("Some *text*.")
    assert_equal "Who I am", find("#field-lead").value

    click_on "Preview"
    assert find("#body-panel-preview").has_css?("em", text: "text")
    assert_accessible
    click_on "Edit"

    click_button "Publish"
    assert_text "Translations"
    page_row = Hanami.app["repos.page_repo"].find_public(slug: "about", language: "en")
    assert_equal ["Who I am", "Some *text*."], [page_row.lead, page_row.body]
  end
end
