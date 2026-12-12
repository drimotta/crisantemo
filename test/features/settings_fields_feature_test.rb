# frozen_string_literal: true

require "test_helper"

# The settings pages' bare fields in a real browser: without borders, the
# text fields share the dropdowns' tint, so every field still reads as one.
class SettingsFieldsFeatureTest < FeatureTest
  setup do
    create_language("en", name: "English")
    sign_in_as_admin
  end

  # The computed background colour of the element matching the selector.
  def background(selector)
    page.evaluate_script("getComputedStyle(document.querySelector(#{selector.to_json})).backgroundColor")
  end

  # The dropdowns' tint, read from the site form's time zone select.
  def dropdown_tint
    visit "/admin/settings"
    background("[name=time_zone]").tap { refute_equal "rgba(0, 0, 0, 0)", _1, "dropdowns are tinted" }
  end

  {
    "/admin/settings" => %w[[name='title[en]'] [name=favicon_url] [name=image_hosts] [name=error_page_404]],
    "/admin/settings/languages" => %w[[name='languages[en][name]'] [name=code] [name=name]],
    "/admin/settings/links/footer" => %w[[name='links[0][kind]'] [name='links[0][url]'] [name='links[0][labels][en]']]
  }.each do |path, fields|
    test "fields on #{path} share the dropdowns' tint" do
      tint = dropdown_tint
      visit path
      fields.each { assert_equal tint, background(_1), "#{_1} on #{path}" }
    end
  end
end
