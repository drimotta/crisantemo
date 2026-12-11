# frozen_string_literal: true

# Drives docs/user-stories/v0.1.0/05-reading.md (POST PAGE) and the slug and
# edit-note rules in 03-writing-posts.md.
RSpec.describe Crisantemo::Repos::PostRepo, "#find_public", :db do
  subject(:repo) { Hanami.app["repos.post_repo"] }

  let(:now) { Time.utc(2026, 6, 1, 12, 0, 0) }
  let(:published_at) { Time.utc(2026, 1, 1) }

  before do
    create_language("en")
    create_language("pt-br")
  end

  def find(slug, language: "en") = repo.find_public(slug:, language:, now:)

  it "returns the post in the requested language" do
    create_post(slug: "p", published_at:,
                translations: {"en" => {title: "Hi"}, "pt-br" => {title: "Oi", lead: "Lide", body: "Corpo."}},
                tags: [{slug: "ruby", names: {"pt-br" => "Rubi"}}])

    post = find("p", language: "pt-br")

    expect(post).to be_a(described_class::PublicPost)
    expect(post).to have_attributes(slug: "p", title: "Oi", lead: "Lide", body: "Corpo.",
                                    published_at:, language: "pt-br", fallback?: false)
    expect(post.tags.map(&:name)).to eq(%w[Rubi])
  end

  it "falls back to English when the requested translation is missing" do
    create_post(slug: "p", translations: {"en" => {title: "Hi"}})

    post = find("p", language: "pt-br")

    expect(post).to have_attributes(title: "Hi", language: "en", fallback?: true)
  end

  it "falls back to English when the requested translation is only a draft" do
    create_post(slug: "p", translations: {"en" => {title: "Hi"}, "pt-br" => {published: false}})

    expect(find("p", language: "pt-br")).to have_attributes(title: "Hi", fallback?: true)
  end

  it "returns nil for unknown, draft, deleted and scheduled posts" do
    create_post(slug: "draft", translations: {"en" => {published: false}})
    create_post(slug: "deleted", deleted_at: now)
    create_post(slug: "scheduled", published_at: now + 60)

    %w[missing draft deleted scheduled].each { expect(find(_1)).to be_nil }
  end

  it "returns nil when neither the language nor English is published" do
    create_post(slug: "p", translations: {"pt-br" => {}})

    expect(find("p", language: "de")).to be_nil
  end

  it "points an old slug to the current one" do
    create_post(slug: "current", old_slugs: %w[first second])

    expect(find("first")).to eq(described_class::Moved.new(slug: "current"))
    expect(find("second")).to eq(described_class::Moved.new(slug: "current"))
  end

  it "does not redirect old slugs of posts the public can't see" do
    create_post(slug: "current", old_slugs: %w[old], deleted_at: now)

    expect(find("old")).to be_nil
  end

  describe "edit note" do
    it "has no edit date when nothing was published after the publication date" do
      create_post(slug: "p", published_at:)

      expect(find("p").edited_at).to be_nil
    end

    it "shows the date of the latest non-minor edit" do
      create_post(slug: "p", published_at:, translations: {"en" => {edits: [
        {published_at: Time.utc(2026, 2, 1)},
        {published_at: Time.utc(2026, 3, 1)},
        {published_at: Time.utc(2026, 4, 1), minor: true}
      ]}})

      post = find("p")
      expect(post.edited_at).to eq(Time.utc(2026, 3, 1))
      expect(post.body).to eq("Edited.")
    end

    it "ignores minor edits entirely" do
      create_post(slug: "p", published_at:,
                  translations: {"en" => {edits: [{published_at: Time.utc(2026, 2, 1), minor: true}]}})

      expect(find("p").edited_at).to be_nil
    end
  end
end
