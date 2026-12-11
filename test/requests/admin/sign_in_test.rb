# frozen_string_literal: true

require "test_helper"

# Drives docs/user-stories/v0.1.0/01-admin-access.md (SIGNING IN) and the
# session and CSRF stories in 10-security.md.
class SignInTest < AdminRequestTest
  def session_cookie = rack_mock_session.cookie_jar["crisantemo_session"]
  def set_cookie_header = Array(last_response.headers["set-cookie"]).join("\n")

  test "a visitor who is not signed in is sent to the sign-in page" do
    %w[/admin /admin/users /admin/posts /admin/posts/new /admin/versions/1
       /admin/tags/suggestions].each do |path|
      admin_get path
      assert_equal 302, last_response.status, path
      assert_equal "/admin/sign-in", URI(last_response.headers["location"]).path, path
    end
  end

  test "signing in with valid credentials starts a session and opens the dashboard" do
    create_admin

    sign_in(email: "ADA@example.com")

    assert_equal 302, last_response.status
    assert_equal "/admin", URI(last_response.headers["location"]).path
    cookie = set_cookie_header.lines.find { _1.start_with?("crisantemo_session=") }
    assert_match(/httponly/i, cookie)
    assert_match(/secure/i, cookie)
    assert_match(/samesite=strict/i, cookie)
    assert_match(%r{path=/admin}i, cookie)

    follow_redirect!
    assert_equal 200, last_response.status
    assert_includes html.at_css("header").text, "Ada"
  end

  test "wrong password and unknown email get the same message" do
    create_admin

    sign_in(password: "wrong password!")
    wrong_password = [last_response.status, html.at_css("[role=alert]").text.strip]

    sign_in(email: "nobody@example.com")
    unknown_email = [last_response.status, html.at_css("[role=alert]").text.strip]

    assert_equal wrong_password, unknown_email
    assert_equal 422, wrong_password.first
    assert_nil session_cookie
  end

  test "the session ID changes at sign-in, so a planted session can't be fixed" do
    create_admin
    planted = Hanami.app["auth.sessions"].start(create_admin(email: "eve@example.com").id).token
    set_cookie "crisantemo_session=#{planted}; path=/admin", URI("https://example.org/admin")

    sign_in

    refute_equal planted, session_cookie
    assert_nil Hanami.app["auth.sessions"].resolve(planted), "the presented session is ended"
  end

  test "signing out destroys the session on the server" do
    sign_in_as_admin
    token = session_cookie

    submit_form("header form[action='/admin/sign-out']")

    assert_equal "/admin/sign-in", URI(last_response.headers["location"]).path
    assert_nil Hanami.app["auth.sessions"].resolve(token)
    admin_get "/admin"
    assert_equal 302, last_response.status
  end

  test "forms without a valid CSRF token are rejected" do
    sign_in_as_admin
    token = session_cookie

    admin_post "/admin/sign-out"
    assert_equal 403, last_response.status
    admin_post "/admin/sign-out", _csrf: "forged"
    assert_equal 403, last_response.status
    refute_nil Hanami.app["auth.sessions"].resolve(token), "nothing changed"
  end

  test "the sign-in form itself needs its CSRF token" do
    create_admin
    admin_get "/admin/sign-in"

    admin_post "/admin/sign-in", email: "ada@example.com", password: PASSWORD
    assert_equal 403, last_response.status
  end

  test "too many failed attempts from one address are refused before checking the password" do
    create_admin
    10.times { sign_in(email: "x#{_1}@example.com", password: "wrong password!") }

    sign_in
    assert_equal 429, last_response.status
    assert_nil session_cookie
  end

  test "too many failed attempts on one account are refused" do
    create_admin
    5.times { |i| sign_in(password: "wrong password #{i}", ) }

    sign_in(email: "ada@example.com")
    assert_equal 429, last_response.status
  end

  test "admin pages are never cached and are in English" do
    sign_in_as_admin

    assert_equal "no-store", last_response.headers["cache-control"]
    assert_equal "en", html.at_css("html")["lang"]
  end

  test "the public site sets no cookies" do
    sign_in_as_admin
    get "https://example.org/"

    assert_empty set_cookie_header
  end
end
