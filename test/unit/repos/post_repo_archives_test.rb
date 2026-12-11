# frozen_string_literal: true

require "test_helper"

# Drives docs/user-stories/v0.1.0/05-reading.md (ARCHIVES).
class PostRepoArchivesTest < DBTest
  NOW = Time.utc(2026, 6, 1, 12)

  setup do
    create_language("en")
    create_language("pt-br")
  end

  def repo = Hanami.app["repos.post_repo"]

  test "listing with a month lists only posts published in that month" do
    create_post(slug: "feb-end", published_at: Time.utc(2026, 2, 28, 23, 59, 59))
    create_post(slug: "mar-start", published_at: Time.utc(2026, 3, 1))
    create_post(slug: "mar-end", published_at: Time.utc(2026, 3, 31, 23, 59, 59))
    create_post(slug: "apr-start", published_at: Time.utc(2026, 4, 1))

    listing = repo.listing(language: "en", now: NOW, page: 1, month: Date.new(2026, 3, 1))

    assert_equal %w[mar-end mar-start], listing.entries.map(&:slug)
  end

  test "listing with a tag lists only posts with that tag, keeping all their tags" do
    create_post(slug: "tagged", tags: %w[ruby web])
    create_post(slug: "other", tags: %w[web])

    listing = repo.listing(language: "en", now: NOW, page: 1, tag: "ruby")

    assert_equal %w[tagged], listing.entries.map(&:slug)
    assert_equal %w[ruby web], listing.entries.first.tags.map(&:slug)
  end

  test "months lists months with public posts in the language, newest first, with counts" do
    create_post(slug: "a", published_at: Time.utc(2026, 3, 2))
    create_post(slug: "b", published_at: Time.utc(2026, 3, 20))
    create_post(slug: "c", published_at: Time.utc(2025, 12, 31))
    create_post(slug: "pt", published_at: Time.utc(2026, 1, 5), translations: {"pt-br" => {}})
    create_post(slug: "scheduled", published_at: NOW + 1)
    create_post(slug: "draft", published_at: Time.utc(2026, 4, 1), translations: {"en" => {published: false}})

    months = repo.months(language: "en", now: NOW)

    assert_equal [[Date.new(2026, 3, 1), 2], [Date.new(2025, 12, 1), 1]], months.map { [_1.month, _1.count] }
  end

  test "tags in use are tags of public posts in the language, named in it, sorted by name" do
    create_post(slug: "a", translations: {"en" => {}, "pt-br" => {}},
                tags: [{slug: "web", names: {"en" => "Web", "pt-br" => "Web"}},
                       {slug: "ruby", names: {"en" => "Ruby", "pt-br" => "Rubi"}}])
    create_post(slug: "b", translations: {"en" => {}}, tags: [{slug: "english", names: {"en" => "English"}}])
    create_post(slug: "c", translations: {"pt-br" => {published: false}}, tags: %w[draft-only])

    assert_equal [%w[ruby Rubi], %w[web Web]],
                 repo.tags_in_use(language: "pt-br", now: NOW).map { [_1.slug, _1.name] }
  end

  test "find_tag names the tag in the language, falling back to English" do
    create_post(slug: "a", tags: [{slug: "ruby", names: {"en" => "Ruby"}}])

    assert_attributes repo.find_tag(slug: "ruby", language: "pt-br"), slug: "ruby", name: "Ruby"
    assert_nil repo.find_tag(slug: "missing", language: "en")
  end
end
