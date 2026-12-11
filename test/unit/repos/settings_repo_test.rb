# frozen_string_literal: true

require "test_helper"

# Drives docs/user-stories/v0.1.0/02-site-settings.md (read side).
class SettingsRepoTest < DBTest
  def repo = Hanami.app["repos.settings_repo"]
  def sidebar = repo.site.sidebar_components.map { [_1.key, _1.visible] }

  test "has sensible defaults when nothing is configured" do
    site = repo.site

    assert_equal "Crisantemo", site.title("en")
    assert_equal "", site.description("en")
    assert_attributes site, time_zone: "UTC", favicon_url: nil, copyright_holder: "", license: "",
                            image_hosts: [], error_page_ids: {}
    assert_equal [["languages", true], ["links", true], ["months", true], ["tags", true], ["search", true]],
                 sidebar
  end

  test "translates title and description, falling back to English" do
    repo.update(title: {"en" => "Blog", "pt-br" => "Blogue"}, description: {"en" => "About things"})

    site = repo.site
    assert_equal "Blogue", site.title("pt-br")
    assert_equal "Blog", site.title("de")
    assert_equal "About things", site.description("pt-br")
  end

  test "stores scalar and list settings" do
    repo.update(time_zone: "America/Sao_Paulo", favicon_url: "https://img.example/f.ico",
                copyright_holder: "Me", license: "CC BY 4.0",
                image_hosts: ["img.example", "cdn.example"],
                error_page_ids: {"404" => 3, "500" => 4})

    site = repo.site
    assert_attributes site, time_zone: "America/Sao_Paulo", favicon_url: "https://img.example/f.ico",
                            copyright_holder: "Me", license: "CC BY 4.0",
                            image_hosts: ["img.example", "cdn.example"]
    assert_equal({404 => 3, 500 => 4}, site.error_page_ids)
  end

  test "keeps the sidebar order and visibility, adding components it doesn't know yet" do
    repo.update(sidebar_components: [{key: "search", visible: true}, {key: "tags", visible: false}])

    assert_equal [["search", true], ["tags", false], ["languages", true], ["links", true], ["months", true]],
                 sidebar
  end

  test "rejects unknown sidebar components and invalid time zones" do
    error = assert_raises(ArgumentError) { repo.update(sidebar_components: [{key: "ads", visible: true}]) }
    assert_match(/ads/, error.message)

    error = assert_raises(ArgumentError) { repo.update(time_zone: "Mars/Olympus") }
    assert_match(/time zone/, error.message)
  end

  test "converts a UTC time to the site time zone" do
    repo.update(time_zone: "America/Sao_Paulo")

    local = repo.site.local_time(Time.utc(2026, 3, 1, 2, 0))

    assert_equal [2026, 2, 28, 23], [local.year, local.month, local.day, local.hour]
  end
end
