# frozen_string_literal: true

# Drives docs/user-stories/v0.1.0/05-reading.md (ARCHIVES).
RSpec.describe Crisantemo::Repos::PostRepo, "archives", :db do
  subject(:repo) { Hanami.app["repos.post_repo"] }

  let(:now) { Time.utc(2026, 6, 1, 12) }

  before do
    create_language("en")
    create_language("pt-br")
  end

  describe "#listing with a month" do
    it "lists only posts published in that month" do
      create_post(slug: "feb-end", published_at: Time.utc(2026, 2, 28, 23, 59, 59))
      create_post(slug: "mar-start", published_at: Time.utc(2026, 3, 1))
      create_post(slug: "mar-end", published_at: Time.utc(2026, 3, 31, 23, 59, 59))
      create_post(slug: "apr-start", published_at: Time.utc(2026, 4, 1))

      listing = repo.listing(language: "en", now:, page: 1, month: Date.new(2026, 3, 1))

      expect(listing.entries.map(&:slug)).to eq(%w[mar-end mar-start])
    end
  end

  describe "#listing with a tag" do
    it "lists only posts with that tag, keeping all their tags" do
      create_post(slug: "tagged", tags: %w[ruby web])
      create_post(slug: "other", tags: %w[web])

      listing = repo.listing(language: "en", now:, page: 1, tag: "ruby")

      expect(listing.entries.map(&:slug)).to eq(%w[tagged])
      expect(listing.entries.first.tags.map(&:slug)).to eq(%w[ruby web])
    end
  end

  describe "#months" do
    it "lists months with public posts in the language, newest first, with counts" do
      create_post(slug: "a", published_at: Time.utc(2026, 3, 2))
      create_post(slug: "b", published_at: Time.utc(2026, 3, 20))
      create_post(slug: "c", published_at: Time.utc(2025, 12, 31))
      create_post(slug: "pt", published_at: Time.utc(2026, 1, 5), translations: {"pt-br" => {}})
      create_post(slug: "scheduled", published_at: now + 1)
      create_post(slug: "draft", published_at: Time.utc(2026, 4, 1), translations: {"en" => {published: false}})

      months = repo.months(language: "en", now:)

      expect(months.map { [_1.month, _1.count] })
        .to eq([[Date.new(2026, 3, 1), 2], [Date.new(2025, 12, 1), 1]])
    end
  end

  describe "#tags_in_use" do
    it "lists tags of public posts in the language, named in it, sorted by name" do
      create_post(slug: "a", translations: {"en" => {}, "pt-br" => {}},
                  tags: [{slug: "web", names: {"en" => "Web", "pt-br" => "Web"}},
                         {slug: "ruby", names: {"en" => "Ruby", "pt-br" => "Rubi"}}])
      create_post(slug: "b", translations: {"en" => {}}, tags: [{slug: "english", names: {"en" => "English"}}])
      create_post(slug: "c", translations: {"pt-br" => {published: false}}, tags: %w[draft-only])

      expect(repo.tags_in_use(language: "pt-br", now:).map { [_1.slug, _1.name] })
        .to eq([%w[ruby Rubi], %w[web Web]])
    end
  end

  describe "#find_tag" do
    it "returns the tag named in the language, falling back to English" do
      create_post(slug: "a", tags: [{slug: "ruby", names: {"en" => "Ruby"}}])

      expect(repo.find_tag(slug: "ruby", language: "pt-br")).to have_attributes(slug: "ruby", name: "Ruby")
      expect(repo.find_tag(slug: "missing", language: "en")).to be_nil
    end
  end
end
