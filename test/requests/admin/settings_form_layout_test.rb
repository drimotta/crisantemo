# frozen_string_literal: true

require "test_helper"

# The site settings form's look, in the post editor's design language
# (post_form_layout_test.rb): borderless fields whose captions and hints
# stay only for assistive tech, the placeholder naming each field.
class AdminSettingsFormLayoutTest < AdminRequestTest
  setup do
    create_language("pt-br", name: "Português", position: 1)
    sign_in_as_admin
    admin_get "/admin/settings"
  end

  def form = html.at_css("main form.settings-form") || flunk("no settings form")
  def field(name) = form.at_css("[name='#{name}']:not([type=hidden])") || flunk("no #{name} field")

  # Asserts the field is bare (borderless), its label visually hidden, and,
  # when given, its placeholder.
  def assert_bare(name, placeholder: nil)
    assert_includes field(name)["class"].to_s.split, "bare", "#{name} is borderless"
    label = form.at_css("label[for='#{field(name)["id"]}']") or flunk "#{name} needs a label"
    assert_includes label["class"].to_s.split, "sr-only", "#{name}'s caption is visually hidden"
    assert_equal placeholder, field(name)["placeholder"], "#{name}'s placeholder" if placeholder
  end

  test "text fields are bare, named by their placeholders" do
    assert_bare "title[en]", placeholder: "Title (English)"
    assert_bare "title[pt-br]", placeholder: "Title (Português)"
    assert_bare "description[en]", placeholder: "Description (English)"
    assert_bare "favicon_url", placeholder: "Favicon URL (optional), https://…"
    assert_bare "copyright_holder", placeholder: "Copyright holder"
    assert_bare "license", placeholder: "License, e.g. CC BY 4.0 or All rights reserved"
    assert_bare "image_hosts", placeholder: "Allowed image hosts, one per line, e.g. img.example.com"
  end

  test "selects are bare, their options saying what they choose" do
    assert_bare "time_zone"
    assert_bare "error_page_404"
    assert_bare "error_page_500"
    assert_equal "Not found (404): default message", field("error_page_404").at_css("option[value='']").text
    assert_equal "Server error (500): default message", field("error_page_500").at_css("option[value='']").text
  end

  test "an error page option names its status, since the select has no visible caption" do
    create_page(slug: "lost", translations: {"en" => {title: "Lost"}})
    admin_get "/admin/settings"

    assert_includes field("error_page_404").css("option").map(&:text), "Not found (404): Lost"
    assert_includes field("error_page_500").css("option").map(&:text), "Server error (500): Lost"
  end

  test "hints stay for assistive tech only" do
    form.css(".field > .hint, .field > [id$='-hint']").each do |hint|
      assert_includes hint["class"].to_s.split, "sr-only", "#{hint["id"]} is visually hidden"
    end
    assert form.at_css("#field-image-hosts-hint"), "the image hosts hint is still there"
  end
end
