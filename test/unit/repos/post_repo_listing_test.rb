# frozen_string_literal: true

require "test_helper"

# Drives docs/user-stories/v0.1.0/05-reading.md (INDEX) and the scheduling
# rules in 03-writing-posts.md (SCHEDULING).
class PostRepoListingTest < DBTest
  NOW = Time.utc(2026, 6, 1, 12, 0, 0)

  setup do
    create_language("en")
    create_language("pt-br")
  end

  def repo = Hanami.app["repos.post_repo"]
  def listing(language: "en", page: 1) = repo.listing(language:, now: NOW, page:)
  def slugs(listing) = listing.entries.map(&:slug)

  test "lists published posts, most recent first" do
    create_post(slug: "older", published_at: Time.utc(2026, 1, 1))
    create_post(slug: "newer", published_at: Time.utc(2026, 2, 1))

    assert_equal %w[newer older], slugs(listing)
  end

  test "shows the published version's title, abstract, body and date" do
    create_post(slug: "p", published_at: Time.utc(2026, 1, 2, 3, 4, 5),
                translations: {"en" => {title: "Hello", abstract: "Short", body: "Long."}})

    assert_attributes listing.entries.first, title: "Hello", abstract: "Short", body: "Long.",
                                             published_at: Time.utc(2026, 1, 2, 3, 4, 5)
  end

  test "only lists posts translated into the requested language" do
    create_post(slug: "both", translations: {"en" => {}, "pt-br" => {title: "Olá"}})
    create_post(slug: "english-only", translations: {"en" => {}})

    result = listing(language: "pt-br")
    assert_equal %w[both], slugs(result)
    assert_equal "Olá", result.entries.first.title
  end

  test "never lists drafts, deleted posts or scheduled posts" do
    create_post(slug: "draft", translations: {"en" => {published: false}})
    create_post(slug: "deleted", deleted_at: Time.utc(2026, 3, 1))
    create_post(slug: "scheduled", published_at: NOW + 1)
    create_post(slug: "live", published_at: NOW)

    assert_equal %w[live], slugs(listing)
  end

  test "uses only the current slug" do
    create_post(slug: "new-slug", old_slugs: %w[old-slug])

    assert_equal %w[new-slug], slugs(listing)
  end

  test "paginates at 10 posts per page" do
    12.times { |i| create_post(slug: "p#{i}", published_at: Time.utc(2026, 1, i + 1)) }

    first = listing(page: 1)
    second = listing(page: 2)

    assert_equal 10, first.entries.size
    assert_equal %w[p1 p0], slugs(second)
    assert_equal [1, 2], [first.page, first.total_pages]
    refute second.out_of_range?
    assert listing(page: 3).out_of_range?
  end

  test "treats an empty first page as in range" do
    refute listing.out_of_range?
    assert_equal 1, listing.total_pages
  end

  test "includes tags named in the requested language, falling back to English" do
    create_post(slug: "p", translations: {"en" => {}, "pt-br" => {}},
                tags: [{slug: "ruby", names: {"en" => "Ruby", "pt-br" => "Rubi"}},
                       {slug: "web", names: {"en" => "Web"}}])

    tags = listing(language: "pt-br").entries.first.tags
    assert_equal [%w[ruby Rubi], %w[web Web]], tags.map { [_1.slug, _1.name] }.sort
  end
end
