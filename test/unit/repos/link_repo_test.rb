# frozen_string_literal: true

require "test_helper"

# Drives the SIDEBAR and COPYRIGHT AND FOOTER stories in
# docs/user-stories/v0.1.0/02-site-settings.md (read side).
class LinkRepoTest < DBTest
  setup do
    create_language("en")
    create_language("pt-br")
  end

  def repo = Hanami.app["repos.link_repo"]

  test "lists an area's links in order, with page titles and external labels in the language" do
    about = create_page(slug: "about", translations: {"en" => {title: "About"}, "pt-br" => {title: "Sobre"}})
    repo.replace(area: "footer", links: [
      {url: "https://bsky.app/profile/me", labels: {"en" => "Bluesky", "pt-br" => "No Bluesky"}},
      {page_id: about}
    ])
    repo.replace(area: "sidebar", links: [{url: "https://example.com", labels: {"en" => "Example"}}])

    links = repo.for_area("footer", language: "pt-br")

    assert_equal [["No Bluesky", nil, "https://bsky.app/profile/me"], ["Sobre", "about", nil]],
                 links.map { [_1.label, _1.page_slug, _1.url] }
    assert_equal %w[Example], repo.for_area("sidebar", language: "pt-br").map(&:label)
  end

  test "hides links to deleted pages" do
    gone = create_page(slug: "gone", deleted_at: Time.utc(2026, 1, 1))
    repo.replace(area: "footer", links: [{page_id: gone}])

    assert_equal [], repo.for_area("footer", language: "en")
  end

  test "rejects links that are neither a page nor an http(s) URL" do
    error = assert_raises(ArgumentError) do
      repo.replace(area: "footer", links: [{url: "javascript:alert(1)", labels: {"en" => "x"}}])
    end
    assert_match(/URL/, error.message)

    assert_raises(ArgumentError) { repo.replace(area: "footer", links: [{}]) }

    error = assert_raises(ArgumentError) { repo.replace(area: "header", links: []) }
    assert_match(/area/, error.message)
  end
end
