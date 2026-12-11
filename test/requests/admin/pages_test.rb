# frozen_string_literal: true

require "test_helper"

# Drives docs/user-stories/v0.1.0/04-static-pages.md (MANAGING STATIC PAGES).
class AdminPagesTest < AdminRequestTest
  setup do
    create_language("pt-br", name: "Português", position: 1)
    Hanami.app["repos.settings_repo"].update(image_hosts: ["img.example"])
    sign_in_as_admin
  end

  def public_page(slug, language: "en") = Hanami.app["repos.page_repo"].find_public(slug:, language:)
  def page_id = URI(last_response.headers["location"]).path[%r{/admin/pages/(\d+)}, 1].to_i

  def create_via_form(slug: "about", **fields)
    admin_get "/admin/pages/new"
    submit_form("main form", {"slug" => slug, "title" => "About", "lead" => "Who.", "body" => "Me."}.merge(fields))
  end

  test "creating a page publishes it immediately" do
    create_via_form

    assert_equal 302, last_response.status
    assert_equal "About", public_page("about").title
  end

  test "validates slug, title and images" do
    create_post(slug: "taken")
    create_via_form(slug: "taken", title: "", body: "![](https://img.example/a.jpg)")

    assert_equal 422, last_response.status
    %w[slug title body].each { assert_equal "true", html.at_css("[name=#{_1}]")["aria-invalid"], _1 }
  end

  test "lists pages" do
    create_via_form
    admin_get "/admin/pages"

    assert_includes html.at_css("main table tbody").text, "About"
  end

  test "adds a translation, which is public at once" do
    create_via_form
    id = page_id

    admin_get "/admin/pages/#{id}/pt-br"
    submit_form("form[action='/admin/pages/#{id}/pt-br']", "title" => "Sobre", "body" => "Eu.")

    assert_equal "Sobre", public_page("about", language: "pt-br").title
  end

  test "edits a translation" do
    create_via_form
    id = page_id

    admin_get "/admin/pages/#{id}/en"
    submit_form("form[action='/admin/pages/#{id}/en']", "body" => "Changed.")

    assert_equal "Changed.", public_page("about").body
  end

  test "changes the slug" do
    create_via_form
    id = page_id

    admin_get "/admin/pages/#{id}"
    submit_form("form[action='/admin/pages/#{id}']", "slug" => "about-me")

    refute_nil public_page("about-me")
  end

  test "soft-deletes a page, hiding it and its links" do
    create_via_form
    id = page_id
    Hanami.app["repos.link_repo"].replace(area: "footer", links: [{page_id: id}])

    admin_get "/admin/pages/#{id}"
    submit_form("form[action='/admin/pages/#{id}/delete']")

    assert_nil public_page("about")
    assert_empty Hanami.app["repos.link_repo"].for_area("footer", language: "en")
  end

  test "warns before deleting a page used as an error page" do
    create_via_form(slug: "lost")
    id = page_id
    Hanami.app["repos.settings_repo"].update(error_page_ids: {"404" => id})

    admin_get "/admin/pages/#{id}"
    submit_form("form[action='/admin/pages/#{id}/delete']")
    refute_nil public_page("lost"), "not deleted yet"
    assert_includes html.at_css("[role=alert]").text, "404"

    submit_form("form[action='/admin/pages/#{id}/delete']")
    assert_nil public_page("lost")
  end
end
