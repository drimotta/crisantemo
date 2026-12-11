# frozen_string_literal: true

require "test_helper"

# Drives docs/user-stories/v0.1.0/10-security.md (headers, CSP, image hosts).
class SecurityHeadersTest < RequestTest
  setup do
    create_language("en", name: "English")
  end

  def csp = last_response.headers["content-security-policy"].split(";").map(&:strip).to_h { _1.split(" ", 2) }

  test "every response carries a strict Content-Security-Policy" do
    ["/", "/missing", "/feed", "/robots.txt"].each do |path|
      get path
      policy = csp

      assert_equal "'self'", policy["script-src"], path
      assert_equal "'self'", policy["style-src"], path
      assert_equal "'none'", policy["frame-ancestors"], path
      assert_equal "'none'", policy["object-src"], path
      refute_includes last_response.headers["content-security-policy"], "unsafe-inline", path
      refute_includes last_response.headers["content-security-policy"], "unsafe-eval", path
    end
  end

  test "every response carries the other hardening headers" do
    get "/"

    headers = last_response.headers
    assert_match(/max-age=\d+/, headers["strict-transport-security"])
    assert_equal "nosniff", headers["x-content-type-options"]
    assert_equal "strict-origin-when-cross-origin", headers["referrer-policy"]
    assert_equal "DENY", headers["x-frame-options"]
    assert headers["permissions-policy"]
  end

  test "images may only come from this site and the allowed hosts" do
    get "/"
    assert_equal "'self'", csp["img-src"]

    Hanami.app["repos.settings_repo"].update(image_hosts: ["img.example", "cdn.example"],
                                             favicon_url: "https://icons.example/f.ico")
    get "/"
    assert_equal "'self' https://img.example https://cdn.example https://icons.example", csp["img-src"]
  end

  test "admin pages may also show images the admin picks, from blob: URLs, for previews" do
    get "/admin/sign-in"
    assert_equal "'self' blob:", csp["img-src"]

    get "/"
    refute_includes csp["img-src"], "blob:", "public pages don't need them"
  end
end
