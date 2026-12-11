# frozen_string_literal: true

# Drives docs/user-stories/v0.1.0/05-reading.md (INDEX) and the scheduling
# rules in 03-writing-posts.md (SCHEDULING).
RSpec.describe Crisantemo::Repos::PostRepo, "#listing", :db do
  subject(:repo) { Hanami.app["repos.post_repo"] }

  let(:now) { Time.utc(2026, 6, 1, 12, 0, 0) }

  before do
    create_language("en")
    create_language("pt-br")
  end

  def listing(language: "en", page: 1) = repo.listing(language:, now:, page:)

  it "lists published posts, most recent first" do
    create_post(slug: "older", published_at: Time.utc(2026, 1, 1))
    create_post(slug: "newer", published_at: Time.utc(2026, 2, 1))

    expect(listing.entries.map(&:slug)).to eq(%w[newer older])
  end

  it "shows the published version's title, abstract, body and date" do
    create_post(slug: "p", published_at: Time.utc(2026, 1, 2, 3, 4, 5),
                translations: {"en" => {title: "Hello", abstract: "Short", body: "Long."}})

    entry = listing.entries.first
    expect(entry).to have_attributes(title: "Hello", abstract: "Short", body: "Long.",
                                     published_at: Time.utc(2026, 1, 2, 3, 4, 5))
  end

  it "only lists posts translated into the requested language" do
    create_post(slug: "both", translations: {"en" => {}, "pt-br" => {title: "Olá"}})
    create_post(slug: "english-only", translations: {"en" => {}})

    entries = listing(language: "pt-br").entries
    expect(entries.map(&:slug)).to eq(%w[both])
    expect(entries.first.title).to eq("Olá")
  end

  it "never lists drafts, deleted posts or scheduled posts" do
    create_post(slug: "draft", translations: {"en" => {published: false}})
    create_post(slug: "deleted", deleted_at: Time.utc(2026, 3, 1))
    create_post(slug: "scheduled", published_at: now + 1)
    create_post(slug: "live", published_at: now)

    expect(listing.entries.map(&:slug)).to eq(%w[live])
  end

  it "uses only the current slug" do
    create_post(slug: "new-slug", old_slugs: %w[old-slug])

    expect(listing.entries.map(&:slug)).to eq(%w[new-slug])
  end

  it "paginates at 10 posts per page" do
    12.times { |i| create_post(slug: "p#{i}", published_at: Time.utc(2026, 1, i + 1)) }

    first = listing(page: 1)
    second = listing(page: 2)

    expect(first.entries.size).to eq(10)
    expect(second.entries.map(&:slug)).to eq(%w[p1 p0])
    expect([first.page, first.total_pages]).to eq([1, 2])
    expect(second.out_of_range?).to be(false)
    expect(listing(page: 3).out_of_range?).to be(true)
  end

  it "treats an empty first page as in range" do
    expect(listing.out_of_range?).to be(false)
    expect(listing.total_pages).to eq(1)
  end

  it "includes tags named in the requested language, falling back to English" do
    create_post(slug: "p", translations: {"en" => {}, "pt-br" => {}},
                tags: [{slug: "ruby", names: {"en" => "Ruby", "pt-br" => "Rubi"}},
                       {slug: "web", names: {"en" => "Web"}}])

    tags = listing(language: "pt-br").entries.first.tags
    expect(tags.map { [_1.slug, _1.name] }).to contain_exactly(%w[ruby Rubi], %w[web Web])
  end
end
