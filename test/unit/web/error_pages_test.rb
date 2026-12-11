# frozen_string_literal: true

require "test_helper"
require "rack/mock"

# Drives docs/user-stories/v0.1.0/09-error-pages.md at the middleware level.
class ErrorPagesTest < Hanami::Minitest::Test
  ErrorPages = Crisantemo::Web::ErrorPages

  # Fake app: "/__error[/lang]" renders an error page that echoes what it
  # was asked for; other paths answer what each test sets up.
  def app(&main)
    lambda do |env|
      if env["PATH_INFO"].start_with?(ErrorPages::ERROR_PATH)
        status = env[ErrorPages::STATUS_KEY]
        [status, {"content-type" => "text/html", ErrorPages::MARKER => "1"},
         ["error page #{status} #{env["PATH_INFO"]}"]]
      else
        main.call(env)
      end
    end
  end

  def call(app, path = "/x", language: nil, fallback: "fallback 500")
    env = Rack::MockRequest.env_for(path)
    env[Crisantemo::Web::LanguageSuffix::ENV_KEY] = language if language
    status, headers, body = ErrorPages.new(app, fallback_html: fallback, logger: Logger.new(nil)).call(env)
    [status, headers, body.each.to_a.join]
  end

  test "passes successful responses through untouched" do
    assert_equal [200, {}, "ok"], call(app { [200, {}, ["ok"]] })
  end

  test "replaces a 404 with the error page, keeping the status" do
    status, headers, body = call(app { [404, {}, ["Not Found"]] })

    assert_equal 404, status
    assert_equal "error page 404 /__error", body
    refute headers.key?(ErrorPages::MARKER), "the internal marker never leaves the app"
  end

  test "renders the error page in the request's language" do
    _, _, body = call(app { |env| env[Crisantemo::Web::LanguageSuffix::ENV_KEY] = "pt-br"; [404, {}, []] })

    assert_equal "error page 404 /__error/pt-br", body
  end

  test "replaces a 500 response" do
    status, _, body = call(app { [500, {}, ["oops"]] })

    assert_equal [500, "error page 500 /__error"], [status, body]
  end

  test "turns an exception into the 500 page without leaking details" do
    status, _, body = call(app { raise "secret stack detail" })

    assert_equal 500, status
    assert_equal "error page 500 /__error", body
  end

  test "treats the router's not-found error (raised in production) as a 404" do
    status, _, body = call(app { raise Hanami::Router::NotFoundError.new({"PATH_INFO" => "/x"}) })

    assert_equal [404, "error page 404 /__error"], [status, body]
  end

  test "serves the pre-rendered page when the error page itself fails" do
    broken = ->(_env) { raise "database unavailable" }

    status, headers, body = call(broken, fallback: "<p>Pre-rendered</p>")

    assert_equal 500, status
    assert_equal "<p>Pre-rendered</p>", body
    assert_match %r{text/html}, headers["content-type"]
  end

  test "leaves other statuses alone" do
    assert_equal 429, call(app { [429, {}, ["slow down"]] }).first
    assert_equal 301, call(app { [301, {"location" => "/"}, []] }).first
  end
end
