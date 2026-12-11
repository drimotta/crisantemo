# frozen_string_literal: true

require "test_helper"

# Counts shown on the admin dashboard.
class AdminStatsRepoTest < DBTest
  NOW = Time.utc(2026, 6, 1, 12)

  setup do
    create_language("en")
    create_language("pt-br")
  end

  test "counts posts by state, pages, tags and users" do
    create_post(slug: "live", published_at: NOW - 60, tags: %w[ruby web])
    create_post(slug: "live-pt", published_at: NOW - 60, translations: {"en" => {published: false}, "pt-br" => {}})
    create_post(slug: "draft", translations: {"en" => {published: false}})
    create_post(slug: "scheduled", published_at: NOW + 3600)
    create_post(slug: "deleted", deleted_at: NOW - 1)
    create_page(slug: "about")
    create_page(slug: "gone", deleted_at: NOW - 1)
    Hanami.app["auth.users"].create(display_name: "Ada", email: "ada@example.com", password: "a long passphrase")

    stats = Hanami.app["repos.admin_stats_repo"].counts(now: NOW)

    assert_attributes stats, published: 2, drafts: 1, scheduled: 1, deleted: 1, pages: 1, tags: 2, users: 1
  end
end
