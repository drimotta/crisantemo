# frozen_string_literal: true

require "test_helper"

# The static page editor's look (docs/user-stories/v0.1.0/04-static-pages.md),
# like the post editor's (post_form_layout_test.rb): borderless fields
# without visible captions, in the order and type of the published page.
class AdminPageFormLayoutTest < AdminRequestTest
  setup do
    sign_in_as_admin
  end

  def form = html.at_css("main form.post-editor") || flunk("no editor form")
  def field(name) = form.at_css("[name='#{name}']:not([type=hidden])")

  def assert_bare(name, placeholder: nil, klass: nil)
    assert_includes field(name)["class"].to_s.split, "bare", "#{name} is borderless"
    label = form.at_css("label[for='#{field(name)["id"]}']") or flunk "#{name} needs a label"
    assert_includes label["class"].to_s.split, "sr-only", "#{name}'s caption is visually hidden"
    assert_equal placeholder, field(name)["placeholder"] if placeholder
    assert_includes field(name)["class"].split, klass if klass
  end

  def groups = form.css("> .post-editor-group").map { |g| g.css("[name]:not([type=hidden])").map { _1["name"] } }

  test "the new page form follows the published page: title, slug, lead, body" do
    admin_get "/admin/pages/new"

    assert_equal [%w[title], %w[slug], %w[lead], %w[body]], groups
    assert_bare "title", placeholder: "Title", klass: "post-title"
    assert_bare "slug", placeholder: "/page-slug", klass: "code"
    assert_bare "lead", placeholder: "Lead", klass: "lead"
    assert field("lead").key?("data-single-line")
    assert_bare "body", klass: "body"
    assert_equal %w[Edit Preview], form.css("[data-body-editor] [role=tab]").map { _1.text.strip }
  end

  test "a translation edits title, lead and body the same way" do
    id = create_page(slug: "about", translations: {"en" => {title: "About"}})
    admin_get "/admin/pages/#{id}/en"

    assert_equal [%w[title], %w[lead], %w[body]], groups
    assert_bare "title", klass: "post-title"
    assert form.at_css("[data-body-editor]")
  end

  test "the page's slug form uses the bare code-font slug" do
    id = create_page(slug: "about", translations: {"en" => {title: "About"}})
    admin_get "/admin/pages/#{id}"

    assert_equal [%w[slug]], groups
    assert_bare "slug", placeholder: "/page-slug", klass: "code"
  end
end
