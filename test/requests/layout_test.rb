# frozen_string_literal: true

require "test_helper"

# Drives docs/user-stories/v0.1.0/06-layout-and-accessibility.md and the
# SIDEBAR / FOOTER stories in 02-site-settings.md, at the markup level.
# Script behaviour is covered by the browser tests in test/features.
class LayoutTest < RequestTest
  setup do
    create_language("en", name: "English", position: 0)
    create_language("pt-br", name: "Português", position: 1)
    create_language("de", name: "Deutsch", enabled: false, position: 2)
  end

  def settings = Hanami.app["repos.settings_repo"]
  def links = Hanami.app["repos.link_repo"]
  def sidebar_keys = html.css("aside#sidebar [data-component]").map { _1["data-component"] }

  test "starts with a skip link and has the page landmarks" do
    get "/"

    first_focusable = html.at_css("body a, body button")
    assert_equal "#content", first_focusable["href"]
    %w[header main#content aside#sidebar footer].each { assert html.at_css(_1), _1 }
  end

  test "puts the sidebar after the main content, so it reads below it without scripts" do
    get "/"

    assert_operator html.at_css("main").line, :<, html.at_css("aside#sidebar").line
  end

  test "shows the site title in the language, linking to the localized index" do
    settings.update(title: {"en" => "Notes", "pt-br" => "Notas"}, description: {"pt-br" => "Sobre coisas"})

    get "/pt-br"

    link = html.at_css("header a.site-title")
    assert_equal ["/pt-br", "Notas"], [link["href"], link.text.strip]
    assert_equal "Notas", html.at_css("title").text
    assert_equal "Sobre coisas", html.at_css("meta[name=description]")["content"]
  end

  test "renders sidebar components in the configured order, leaving hidden ones out" do
    settings.update(sidebar_components: [
      {key: "search", visible: true}, {key: "tags", visible: false}, {key: "months", visible: true},
      {key: "languages", visible: true}, {key: "links", visible: true}
    ])

    get "/"

    # Links and months render nothing without content; search and languages always render.
    assert_equal %w[search languages], sidebar_keys
  end

  test "lists the enabled languages, pointing to the current page in each" do
    create_post(slug: "hello", translations: {"en" => {}, "pt-br" => {}})

    get "/hello/pt-br"

    items = html.css("[data-component=languages] a").map { [_1["href"], _1["hreflang"], _1.text.strip] }
    assert_equal [["/hello", "en", "English"], ["/hello/pt-br", "pt-br", "Português"]], items
    assert_equal "page", html.at_css("[data-component=languages] a[hreflang=pt-br]")["aria-current"]
  end

  test "lists months and tags that have posts in the language" do
    create_post(slug: "a", published_at: Time.utc(2026, 3, 1), translations: {"en" => {}, "pt-br" => {}},
                tags: [{slug: "ruby", names: {"pt-br" => "Rubi"}}])

    get "/pt-br"

    month = html.at_css("[data-component=months] a")
    assert_equal ["/archive/2026/03/pt-br", "março de 2026"], [month["href"], month.text.strip]
    tag = html.at_css("[data-component=tags] a")
    assert_equal ["/tags/ruby/pt-br", "Rubi"], [tag["href"], tag.text.strip]
  end

  test "has a search form posting to the localized search page" do
    get "/pt-br"

    form = html.at_css("[data-component=search] form")
    assert_equal ["get", "/search/pt-br"], [form["method"], form["action"]]
    input = form.at_css("input[name=q]")
    assert html.at_css("label[for='#{input["id"]}']"), "search input needs a label"
  end

  test "renders sidebar and footer links, localizing page links" do
    about = create_page(slug: "about", translations: {"en" => {title: "About"}, "pt-br" => {title: "Sobre"}})
    links.replace(area: "sidebar", links: [{page_id: about}])
    links.replace(area: "footer", links: [{url: "https://bsky.app/profile/me", labels: {"en" => "Bluesky"}}])

    get "/pt-br"

    assert_equal [["/about/pt-br", "Sobre"]],
                 html.css("[data-component=links] a").map { [_1["href"], _1.text.strip] }
    assert_equal [["https://bsky.app/profile/me", "Bluesky"]],
                 html.css("footer nav a").map { [_1["href"], _1.text.strip] }
  end

  test "shows the copyright holder and license in the footer" do
    settings.update(copyright_holder: "Me", license: "CC BY 4.0")

    get "/"

    text = html.at_css("footer").text.squeeze(" ")
    assert_includes text, "© #{Time.now.utc.year} Me"
    assert_includes text, "CC BY 4.0"
  end

  test "renders the script-only controls hidden, wired for accessibility" do
    get "/"

    toggle = html.at_css("button[aria-controls=sidebar]")
    assert_equal "false", toggle["aria-expanded"]
    assert toggle.key?("hidden"), "the sidebar toggle only appears when scripts run"
    theme = html.at_css("button[data-theme-toggle]")
    assert theme.key?("hidden"), "the theme toggle only appears when scripts run"
  end

  test "asset URLs include the mount path" do
    get "/", {}, {"SCRIPT_NAME" => "/blog"}

    urls = html.css("script[src]").map { _1["src"] } +
           html.css("link[rel=stylesheet], link[rel~=icon]").map { _1["href"] }
    refute_empty urls
    urls.each { assert _1.start_with?("/blog/assets/"), _1 }
  end

  test "loads every script from a file, never inline" do
    get "/"

    scripts = html.css("script")
    refute_empty scripts
    scripts.each { assert _1["src"], "inline script found: #{_1.text[0, 40]}" }
    assert html.at_css("head script[src*=theme]"), "the theme script must load in <head>"
  end
end
