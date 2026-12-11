# frozen_string_literal: true

require "test_helper"

# Drives docs/user-stories/v0.1.0/09-error-pages.md end to end.
class ErrorPagesRequestTest < RequestTest
  setup do
    create_language("en", name: "English")
    create_language("pt-br", name: "Português", position: 1)
  end

  test "an unknown URL answers 404 with a localized message inside the layout" do
    get "/no/such/thing/pt-br"

    assert_equal 404, last_response.status
    assert_equal "pt-br", html.at_css("html")["lang"]
    assert html.at_css("aside#sidebar"), "the normal layout is used"
    assert_includes html.at_css("main").text, "Página não encontrada"
  end

  test "a missing post shows the static page chosen for 404" do
    page_id = create_page(slug: "lost", translations: {"en" => {title: "Lost?", body: "Try the *archive*."},
                                                       "pt-br" => {title: "Perdido?"}})
    Hanami.app["repos.settings_repo"].update(error_page_ids: {"404" => page_id})
    create_post(slug: "draft", translations: {"en" => {published: false}})

    get "/draft"
    assert_equal 404, last_response.status
    assert_equal "Lost?", html.at_css("main h1").text
    assert_includes html.at_css("main").inner_html, "<em>archive</em>"

    get "/draft/pt-br"
    assert_equal "Perdido?", html.at_css("main h1").text
  end

  test "the internal error route can't be used directly to fake other statuses" do
    get "/__error?status=500"

    assert_equal 404, last_response.status
  end
end
