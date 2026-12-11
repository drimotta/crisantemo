# frozen_string_literal: true

require "test_helper"

# Drives docs/user-stories/v0.1.0/10-security.md ("I cannot inject SQL",
# "I cannot inject markup"): hostile input in every public parameter is
# treated as data and never breaks a page.
class InjectionTest < RequestTest
  PAYLOADS = [
    "' OR '1'='1", "1; DROP TABLE posts; --", "\" OR 1=1 --", "%' AND 1=1 --",
    "<script>alert(1)</script>", "../../etc/passwd", "\u0000", "' UNION SELECT password_hash FROM users --"
  ].freeze

  setup do
    create_language("en", name: "English")
    create_post(slug: "hello", translations: {"en" => {title: "Hello"}})
    Hanami.app["rate_limiter"].clear
  end

  test "hostile slugs, tags, months and page numbers are answered without errors" do
    PAYLOADS.each do |payload|
      escaped = Rack::Utils.escape_path(payload)
      ["/#{escaped}", "/tags/#{escaped}", "/archive/#{escaped}/01", "/?page=#{Rack::Utils.escape(payload)}"].each do |path|
        get path
        assert_includes [301, 404], last_response.status, "#{path} answered #{last_response.status}"
      end
    end
  end

  test "hostile search text is searched literally and shown escaped" do
    PAYLOADS.each do |payload|
      get "/search", q: payload
      assert_equal 200, last_response.status, payload.inspect
      refute_includes last_response.body, "<script>alert(1)</script>"
    end
  end

  test "nothing was changed by the attempts" do
    PAYLOADS.each { get "/search", q: _1 }

    assert_equal 1, Hanami.app["relations.posts"].count
    assert_equal "Hello", Hanami.app["repos.post_repo"].find_public(slug: "hello", language: "en", now: Time.now.utc).title
  end
end
