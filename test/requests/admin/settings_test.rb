# frozen_string_literal: true

require "test_helper"

# Drives docs/user-stories/v0.1.0/02-site-settings.md through the admin UI.
class AdminSettingsTest < AdminRequestTest
  setup do
    create_language("pt-br", name: "Português", position: 1)
    sign_in_as_admin
  end

  def site = Hanami.app["repos.settings_repo"].site
  def languages = Hanami.app["repos.language_repo"].all

  test "saves the site details" do
    admin_get "/admin/settings"
    submit_form("form[action='/admin/settings']",
                "title[en]" => "Notes", "title[pt-br]" => "Notas", "description[en]" => "About things",
                "time_zone" => "America/Sao_Paulo", "favicon_url" => "https://icons.example/f.ico",
                "copyright_holder" => "Me", "license" => "CC BY 4.0",
                "image_hosts" => "img.example\ncdn.example\n")

    assert_equal 302, last_response.status
    assert_equal "Notas", site.title("pt-br")
    assert_equal "About things", site.description("en")
    assert_equal "America/Sao_Paulo", site.time_zone
    assert_equal %w[img.example cdn.example], site.image_hosts
    assert_equal ["Me", "CC BY 4.0"], [site.copyright_holder, site.license]

    get "https://example.org/pt-br"
    assert_equal "Notas", html.at_css("header .site-title").text.strip
  end

  test "the site title is required in the default language, and others fall back to it" do
    make_default_language("pt-br")

    admin_get "/admin/settings"
    assert html.at_css("input[name='title[pt-br]']").key?("required")
    refute html.at_css("input[name='title[en]']").key?("required")
    submit_form("form[action='/admin/settings']", "title[en]" => "Notes", "title[pt-br]" => "")
    assert_equal 422, last_response.status

    submit_form("form[action='/admin/settings']", "title[en]" => "", "title[pt-br]" => "Notas")
    assert_equal 302, last_response.status
    assert_equal "Notas", site.title("en")
  end

  test "rejects invalid settings" do
    admin_get "/admin/settings"
    submit_form("form[action='/admin/settings']", "time_zone" => "Mars/Olympus",
                                                  "favicon_url" => "javascript:alert(1)",
                                                  "image_hosts" => "ok.example\nbad host/\n")

    assert_equal 422, last_response.status
    %w[time_zone favicon_url image_hosts].each { assert_equal "true", html.at_css("[name=#{_1}]")["aria-invalid"], _1 }
    assert_equal "UTC", site.time_zone
  end

  test "chooses the error pages" do
    page_id = create_page(slug: "lost")

    admin_get "/admin/settings"
    submit_form("form[action='/admin/settings']", "error_page_404" => page_id.to_s, "error_page_500" => "")

    assert_equal({404 => page_id}, site.error_page_ids)
  end

  test "orders and hides sidebar components" do
    admin_get "/admin/settings"
    submit_form("form[action='/admin/settings']",
                "sidebar[search][position]" => "1", "sidebar[search][visible]" => "1",
                "sidebar[tags][position]" => "2", "sidebar[tags][visible]" => nil,
                "sidebar[languages][position]" => "3", "sidebar[languages][visible]" => "1",
                "sidebar[links][position]" => "4", "sidebar[links][visible]" => "1",
                "sidebar[months][position]" => "5", "sidebar[months][visible]" => "1")

    assert_equal [["search", true], ["tags", false], ["languages", true], ["links", true], ["months", true]],
                 site.sidebar_components.map { [_1.key, _1.visible] }
  end

  test "the sidebar selector lists components in order, with move buttons and switches" do
    admin_get "/admin/settings"
    submit_form("form[action='/admin/settings']",
                "sidebar[search][position]" => "1", "sidebar[tags][position]" => "2",
                "sidebar[tags][visible]" => nil, "sidebar[languages][position]" => "3",
                "sidebar[links][position]" => "4", "sidebar[months][position]" => "5")
    admin_get "/admin/settings"

    list = html.at_css("table[data-reorder]")
    rows = list.css("[data-sidebar-row]")
    assert_equal %w[search tags languages links months], rows.map { _1["data-sidebar-row"] }
    assert html.at_css("script[src*='admin/app']"), "the admin bundle loads"
    status = html.at_css("#sidebar-order-status")
    assert_equal "status", status["role"], "moves are announced in a live region"

    rows.each_with_index do |row, index|
      key = row["data-sidebar-row"]
      # Without JavaScript the numbered positions still order the components.
      position = row.at_css("input[type=number][name='sidebar[#{key}][position]']")
      assert_equal (index + 1).to_s, position["value"]
      assert html.at_css("label[for='#{position["id"]}']"), "position of #{key} is labelled"

      # The script reveals the buttons; they start hidden so no-JS users never see dead controls.
      %w[up down].each do |direction|
        button = row.at_css("button[type=button][data-move=#{direction}]")
        assert button&.key?("hidden"), "#{key} has a hidden Move #{direction} button"
        assert_includes button.text, "Move #{key.capitalize} #{direction}"
      end

      switch = row.at_css("input[type=checkbox][role=switch][name='sidebar[#{key}][visible]']")
      assert_includes switch["class"], "switch"
      assert html.at_css("label[for='#{switch["id"]}']"), "switch for #{key} is labelled"
      assert_equal key != "tags", switch.key?("checked")
    end
  end

  test "the sidebar order saved by the reordered position fields is kept" do
    admin_get "/admin/settings"
    # What the script submits after a drag: every position renumbered 1..n.
    submit_form("form[action='/admin/settings']",
                "sidebar[months][position]" => "1", "sidebar[languages][position]" => "2",
                "sidebar[links][position]" => "3", "sidebar[search][position]" => "4",
                "sidebar[tags][position]" => "5")

    assert_equal %w[months languages links search tags], site.sidebar_components.map(&:key)
  end

  test "enables, disables and orders languages; the default (English) stays enabled" do
    create_language("de", name: "Deutsch", enabled: false, position: 2)

    admin_get "/admin/settings/languages"
    submit_form("form[action='/admin/settings/languages']",
                "languages[en][position]" => "0",
                "languages[de][enabled]" => "1", "languages[de][position]" => "1",
                "languages[pt-br][position]" => "2", "languages[pt-br][enabled]" => nil)

    assert_equal [["en", true], ["de", true], ["pt-br", false]], languages.map { [_1.code, _1.enabled] }

    get "https://example.org/hello/pt-br"
    assert_equal 404, last_response.status
  end

  test "the languages list is reorderable, with move buttons and enable switches" do
    create_language("de", name: "Deutsch", enabled: false, position: 2)

    admin_get "/admin/settings/languages"
    list = html.at_css("table[data-reorder]")
    assert list, "languages sit in a reorderable list"
    status = html.at_css("##{list["data-reorder-status"]}")
    assert_equal "status", status["role"], "moves are announced in a live region"
    rows = list.css("[data-reorder-item]")
    assert_equal %w[English Português Deutsch], rows.map { _1["data-label"] }

    rows.zip(%w[en pt-br de]).each_with_index do |(row, code), index|
      name = row["data-label"]
      # Without JavaScript the numbered positions still order the languages.
      position = row.at_css("[data-position-field] input[type=number][name='languages[#{code}][position]']")
      assert_equal (index + 1).to_s, position["value"]
      assert html.at_css("label[for='#{position["id"]}']"), "position of #{name} is labelled"
      assert row.at_css("[data-drag-handle][hidden]")
      %w[up down].each do |direction|
        button = row.at_css("button[type=button][data-move=#{direction}]")
        assert button&.key?("hidden"), "#{name} has a hidden Move #{direction} button"
        assert_includes button.text, "Move #{name} #{direction}"
      end

      switch = row.at_css("input[type=checkbox][role=switch].switch[name='languages[#{code}][enabled]']")
      assert html.at_css("label[for='#{switch["id"]}']"), "switch for #{name} is labelled"
      assert_equal code != "de", switch.key?("checked")
      assert_equal code == "en", switch.key?("disabled"), "only the default's switch is locked on"
    end
  end

  test "the languages order saved by the reordered position fields is kept" do
    admin_get "/admin/settings/languages"
    # What the script submits after a drag: every position renumbered 1..n.
    submit_form("form[action='/admin/settings/languages']",
                "languages[pt-br][position]" => "1", "languages[en][position]" => "2")

    assert_equal %w[pt-br en], languages.map(&:code)
    assert languages.all?(&:enabled), "the locked default switch submits nothing, and stays enabled"
  end

  test "chooses the default language, which takes the bare URLs and stays enabled" do
    create_post(slug: "hello", translations: {"en" => {title: "Hello"}, "pt-br" => {title: "Olá"}})

    admin_get "/admin/settings/languages"
    radio = html.at_css("input[type=radio][name=default_language][value=en]")
    assert radio.key?("checked"), "English is the default at first"
    assert html.at_css("label[for='#{radio["id"]}']"), "each choice is labelled"
    submit_form("form[action='/admin/settings/languages']", "default_language" => "pt-br",
                                                            "languages[pt-br][enabled]" => nil)

    assert_equal "pt-br", languages.find(&:default).code
    assert languages.find { _1.code == "pt-br" }.enabled, "the default can't be disabled"
    assert languages.find { _1.code == "en" }.enabled

    get "https://example.org/hello"
    assert_equal "Olá", html.at_css("main h1").text
    get "https://example.org/hello/en"
    assert_equal "Hello", html.at_css("main h1").text
    get "https://example.org/hello/pt-br"
    assert_equal [301, "/hello"], [last_response.status, last_response.headers["location"]]
  end

  test "the default language must be enabled and known" do
    create_language("de", name: "Deutsch", enabled: false, position: 2)

    admin_get "/admin/settings/languages"
    submit_form("form[action='/admin/settings/languages']", "default_language" => "xx")
    assert_equal "en", languages.find(&:default).code, "unknown codes are ignored"

    admin_get "/admin/settings/languages"
    submit_form("form[action='/admin/settings/languages']", "default_language" => "de")
    assert_equal "de", languages.find(&:default).code
    assert languages.find { _1.code == "de" }.enabled, "choosing a disabled language enables it"
  end

  test "adds a language" do
    admin_get "/admin/settings/languages"
    submit_form("form[action='/admin/settings/languages/new']", "code" => "it", "name" => "Italiano")

    assert_includes languages.map(&:code), "it"

    admin_get "/admin/settings/languages"
    submit_form("form[action='/admin/settings/languages/new']", "code" => "Not A Code", "name" => "x")
    assert_equal 422, last_response.status
  end

  test "edits sidebar and footer links" do
    page_id = create_page(slug: "about", translations: {"en" => {title: "About"}})

    admin_get "/admin/settings/links/footer"
    submit_form("form[action='/admin/settings/links/footer']",
                "links[0][kind]" => "page", "links[0][page_id]" => page_id.to_s, "links[0][position]" => "2",
                "links[1][url]" => "https://bsky.app/profile/me", "links[1][labels][en]" => "Bluesky",
                "links[1][labels][pt-br]" => "No Bluesky", "links[1][position]" => "1")

    assert_equal 302, last_response.status
    links = Hanami.app["repos.link_repo"].for_area("footer", language: "pt-br")
    assert_equal ["No Bluesky", "About"], links.map(&:label)

    admin_get "/admin/settings/links/footer"
    submit_form("form[action='/admin/settings/links/footer']", "links[0][remove]" => "1")
    assert_equal ["About"], Hanami.app["repos.link_repo"].for_area("footer", language: "en").map(&:label)
  end

  # Regression: after each save the editor's blank rows for new links
  # looked like saved links, as if every save appended empty links.
  test "saving the links editor stores no empty links and marks the blank rows as new" do
    admin_get "/admin/settings/links/footer"
    submit_form("form[action='/admin/settings/links/footer']",
                "links[0][url]" => "https://bsky.app/profile/me", "links[0][labels][en]" => "Bluesky")
    assert_equal 302, last_response.status

    2.times do
      admin_get "/admin/settings/links/footer"
      submit_form("form[action='/admin/settings/links/footer']")
      assert_equal 302, last_response.status
    end

    stored = Hanami.app["repos.link_repo"].editable("footer")
    assert_equal ["https://bsky.app/profile/me"], stored.map(&:url)

    # The blank rows must read as places to add links, not as saved links:
    # numbered apart, with no position and nothing to remove.
    admin_get "/admin/settings/links/footer"
    form = html.at_css("form[action='/admin/settings/links/footer']")
    assert_equal ["Link 1", "New link 1", "New link 2", "New link 3"], form.css("fieldset legend").map(&:text)
    new_rows = form.css("fieldset.link-row-new")
    assert_equal 3, new_rows.size
    assert new_rows.all? { _1.at_css("input[name$='[position]']")["value"].to_s.empty? }
    assert_empty new_rows.flat_map { _1.css("input[name$='[remove]']").to_a }
  end

  test "saved links are reorderable, with hidden move buttons over the position fields" do
    page_id = create_page(slug: "about", translations: {"en" => {title: "About"}})
    Hanami.app["repos.link_repo"].replace(area: "footer", links: [
      {page_id:}, {url: "https://bsky.app/profile/me", labels: {"en" => "Bluesky"}}
    ])

    admin_get "/admin/settings/links/footer"
    list = html.at_css("[data-reorder]")
    assert list, "saved links sit in a reorderable list"
    status = html.at_css("##{list["data-reorder-status"]}")
    assert_equal "status", status["role"], "moves are announced in a live region"
    items = list.css("[data-reorder-item]")
    assert_equal %w[About Bluesky], items.map { _1["data-label"] }

    items.each_with_index do |item, index|
      position = item.at_css("[data-position-field] input[type=number][name='links[#{index}][position]']")
      assert_equal (index + 1).to_s, position["value"], "the numbers still order links without scripts"
      %w[up down].each do |direction|
        button = item.at_css("button[type=button][data-move=#{direction}]")
        assert button&.key?("hidden"), "#{item["data-label"]} has a hidden Move #{direction} button"
        assert_includes button.text, "Move #{item["data-label"]} #{direction}"
      end
    end
    assert_empty list.css("fieldset.link-row-new"), "blank rows for new links are not reordered"
    assert_equal 3, html.css("fieldset.link-row-new").size
  end

  test "lays out each link row as order and type, then destination, labels and a remove toggle" do
    page_id = create_page(slug: "about", translations: {"en" => {title: "About"}})
    Hanami.app["repos.link_repo"].replace(area: "footer", links: [
      {page_id:}, {url: "https://bsky.app/profile/me", labels: {"en" => "Bluesky"}}
    ])

    admin_get "/admin/settings/links/footer"
    saved = html.css("[data-reorder-item]")
    assert_equal %w[page url], saved.map { _1.at_css(".link-row-meta select[name$='[kind]'] option[selected]")["value"] }
    saved.each_with_index do |row, index|
      meta = row.at_css(".link-row-meta")
      assert meta.at_css("[data-drag-handle]") && meta.at_css("button[data-move=up]"), "reorder controls come first"
      target = row.at_css(".link-row-target")
      assert target.at_css("[data-kind-field=page] select[name='links[#{index}][page_id]']")
      assert target.at_css("[data-kind-field=url] input[name='links[#{index}][url]']")
      assert target.at_css("[data-kind-field=url] input[name='links[#{index}][labels][pt-br]']")
      remove = target.at_css("label.remove-link")
      assert remove.at_css("input[type=checkbox][name='links[#{index}][remove]']"), "the trash icon is the remove checkbox"
      assert remove.at_css("svg.icon")
      assert_includes remove.at_css(".sr-only").text, "Remove"
    end

    blank = html.css("fieldset.link-row-new")
    assert blank.all? { _1.at_css(".link-row-meta select[name$='[kind]'] option[selected][value=url]") }
    assert_empty blank.flat_map { _1.css("[data-drag-handle], label.remove-link").to_a }
  end

  test "saves each link by its type, ignoring the other destination" do
    page_id = create_page(slug: "about", translations: {"en" => {title: "About"}})

    admin_get "/admin/settings/links/footer"
    submit_form("form[action='/admin/settings/links/footer']",
                "links[0][kind]" => "url", "links[0][page_id]" => page_id.to_s,
                "links[0][url]" => "https://bsky.app/profile/me", "links[0][labels][en]" => "Bluesky",
                "links[1][kind]" => "page", "links[1][page_id]" => page_id.to_s,
                "links[1][url]" => "https://ignored.example/")
    assert_equal 302, last_response.status
    stored = Hanami.app["repos.link_repo"].editable("footer")
    assert_equal [[nil, "https://bsky.app/profile/me"], [page_id, nil]], stored.map { [_1.page_id, _1.url] }

    admin_get "/admin/settings/links/footer"
    submit_form("form[action='/admin/settings/links/footer']",
                "links[1][page_id]" => "", "links[1][url]" => "https://bsky.app/profile/me")
    assert_equal 422, last_response.status, "a page link needs a page, even with a URL left over"
  end

  test "rejects unsafe link URLs" do
    admin_get "/admin/settings/links/sidebar"
    submit_form("form[action='/admin/settings/links/sidebar']",
                "links[0][url]" => "javascript:alert(1)", "links[0][labels][en]" => "x")

    assert_equal 422, last_response.status
    assert html.at_css("[role=alert]")
    legends = html.css("form[action='/admin/settings/links/sidebar'] fieldset legend").map(&:text)
    assert_equal ["Link 1", "New link 1", "New link 2"], legends
  end
end
