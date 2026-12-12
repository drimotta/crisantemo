# frozen_string_literal: true

require "test_helper"

# The settings pages' look (site, languages, sidebar and footer links), in
# the post editor's design language (post_form_layout_test.rb): borderless
# fields in a .settings-form, whose captions and hints stay only for
# assistive tech, the placeholder naming each field.
class AdminSettingsFormLayoutTest < AdminRequestTest
  setup do
    create_language("pt-br", name: "Português", position: 1)
    sign_in_as_admin
    admin_get "/admin/settings"
  end

  def form = html.at_css("main form.settings-form") || flunk("no settings form")

  # The named field, which must sit in a settings form (pages may have several).
  def field(name)
    html.at_css("main form.settings-form [name='#{name}']:not([type=hidden])") || flunk("no #{name} field in a settings form")
  end

  # Asserts the field is bare (borderless), its label visually hidden, and,
  # when given, its placeholder.
  def assert_bare(name, placeholder: nil)
    assert_includes field(name)["class"].to_s.split, "bare", "#{name} is borderless"
    label = html.at_css("label[for='#{field(name)["id"]}']") or flunk "#{name} needs a label"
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

  test "the favicon, copyright holder and license share one row" do
    row = form.at_css(".settings-row:has([name=favicon_url])") or flunk "no row for the favicon"
    assert_equal %w[favicon_url copyright_holder license], row.css("[name]").map { _1["name"] }
  end

  test "the two error page selects share one row" do
    row = form.at_css(".settings-row:has([name=error_page_404])") or flunk "no row for the error pages"
    assert_equal %w[error_page_404 error_page_500], row.css("[name]").map { _1["name"] }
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

  test "the languages list names are bare, and adding a language uses bare fields" do
    admin_get "/admin/settings/languages"

    assert_bare "languages[pt-br][name]"
    assert_bare "code", placeholder: "Code, e.g. it or pt-br"
    assert_bare "name", placeholder: "Name in the language itself, e.g. Italiano"
    assert html.at_css("#field-code-hint.sr-only"), "the code hint stays for assistive tech"
    row = html.at_css("form[action$='/languages/new'] .settings-row") or flunk "adding a language is one row"
    assert row.at_css("[name=code]") && row.at_css("[name=name]") && row.at_css("button[type=submit]"),
           "code, name and the button share the row"
  end

  test "link rows use bare fields, the type and position without visible captions" do
    page_id = create_page(slug: "about", translations: {"en" => {title: "About"}})
    Hanami.app["repos.link_repo"].replace(area: "footer", links: [{page_id:}])
    admin_get "/admin/settings/links/footer"

    [0, 1].each do |index| # a saved link, then a blank row for a new one
      assert_bare "links[#{index}][kind]"
      assert_bare "links[#{index}][page_id]"
      assert_bare "links[#{index}][url]", placeholder: "URL, https://…"
      assert_bare "links[#{index}][labels][en]", placeholder: "Label (English)"
      assert_bare "links[#{index}][labels][pt-br]", placeholder: "Label (Português)"
      assert_bare "links[#{index}][position]", placeholder: "Order"
    end
  end
end
