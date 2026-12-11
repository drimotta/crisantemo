# frozen_string_literal: true

# Drives the SIDEBAR and COPYRIGHT AND FOOTER stories in
# docs/user-stories/v0.1.0/02-site-settings.md (read side).
RSpec.describe Crisantemo::Repos::LinkRepo, :db do
  subject(:repo) { Hanami.app["repos.link_repo"] }

  before do
    create_language("en")
    create_language("pt-br")
  end

  it "lists an area's links in order, with page titles and external labels in the language" do
    about = create_page(slug: "about", translations: {"en" => {title: "About"}, "pt-br" => {title: "Sobre"}})
    repo.replace(area: "footer", links: [
      {url: "https://bsky.app/profile/me", labels: {"en" => "Bluesky", "pt-br" => "No Bluesky"}},
      {page_id: about}
    ])
    repo.replace(area: "sidebar", links: [{url: "https://example.com", labels: {"en" => "Example"}}])

    links = repo.for_area("footer", language: "pt-br")

    expect(links.map { [_1.label, _1.page_slug, _1.url] })
      .to eq([["No Bluesky", nil, "https://bsky.app/profile/me"], ["Sobre", "about", nil]])
    expect(repo.for_area("sidebar", language: "pt-br").map(&:label)).to eq(%w[Example])
  end

  it "hides links to deleted pages" do
    gone = create_page(slug: "gone", deleted_at: Time.utc(2026, 1, 1))
    repo.replace(area: "footer", links: [{page_id: gone}])

    expect(repo.for_area("footer", language: "en")).to eq([])
  end

  it "rejects links that are neither a page nor an http(s) URL" do
    expect { repo.replace(area: "footer", links: [{url: "javascript:alert(1)", labels: {"en" => "x"}}]) }
      .to raise_error(ArgumentError, /URL/)
    expect { repo.replace(area: "footer", links: [{}]) }.to raise_error(ArgumentError)
    expect { repo.replace(area: "header", links: []) }.to raise_error(ArgumentError, /area/)
  end
end
