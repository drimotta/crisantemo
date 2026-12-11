# frozen_string_literal: true

require "test_helper"
require "rack/mock"

# Drives docs/user-stories/v0.1.0/05-reading.md (LANGUAGE IN THE URL).
class LanguageSuffixTest < Hanami::Minitest::Test
  Language = Crisantemo::Repos::LanguageRepo::Language
  LANGUAGES = [
    Language.new(code: "en", name: "English", enabled: true, position: 0),
    Language.new(code: "pt-br", name: "Português", enabled: true, position: 1),
    Language.new(code: "de", name: "Deutsch", enabled: false, position: 2)
  ].freeze

  # Echoes what the downstream app sees, so tests can assert on it.
  INNER = ->(env) { [200, {}, ["#{env["PATH_INFO"]}|#{env[Crisantemo::Web::LanguageSuffix::ENV_KEY]}"]] }

  def get(path, script_name: "", query: nil)
    env = Rack::MockRequest.env_for("/", "QUERY_STRING" => query.to_s)
    # Set directly: env_for would parse a path like "//host/x" as a URL.
    env["PATH_INFO"] = path
    env["SCRIPT_NAME"] = script_name
    Crisantemo::Web::LanguageSuffix.new(INNER, languages: -> { LANGUAGES }).call(env)
  end

  def seen(path) = get(path).last.first

  test "passes paths without a language suffix through in English" do
    assert_equal "/some-theme|en", seen("/some-theme")
    assert_equal "/|en", seen("/")
  end

  test "strips an enabled language suffix and records the language" do
    assert_equal "/some-theme|pt-br", seen("/some-theme/pt-br")
    assert_equal "/|pt-br", seen("/pt-br")
    assert_equal "/archive/2026/01|pt-br", seen("/archive/2026/01/pt-br")
  end

  test "redirects the English suffix to the URL without one, keeping mount path and query" do
    status, headers, = get("/some-theme/en", script_name: "/blog", query: "page=2")

    assert_equal 301, status
    assert_equal "/blog/some-theme?page=2", headers["location"]
    assert_equal "/blog/", get("/en", script_name: "/blog")[1]["location"]
  end

  test "never redirects to another host" do
    assert_equal "/evil.example", get("//evil.example/en")[1]["location"]
    refute get("/\\evil.example/en")[1]["location"].start_with?("/\\")
  end

  test "answers 404 for a disabled language" do
    assert_equal 404, get("/some-theme/de").first
  end

  test "leaves unknown trailing segments alone" do
    assert_equal "/some-theme/fr|en", seen("/some-theme/fr")
  end

  test "ignores the admin area" do
    assert_equal "/admin/pt-br|en", seen("/admin/pt-br")
  end

  test "the default language chosen in the admin takes the bare URLs" do
    portuguese_first = [
      Language.new(code: "en", name: "English", enabled: true, position: 0),
      Language.new(code: "pt-br", name: "Português", enabled: true, position: 1, default: true)
    ]
    app = Crisantemo::Web::LanguageSuffix.new(
      ->(env) { [200, {}, ["#{env["PATH_INFO"]}|#{env[Crisantemo::Web::LanguageSuffix::ENV_KEY]}|" \
                           "#{env[Crisantemo::Web::LanguageSuffix::DEFAULT_ENV_KEY]}"]] },
      languages: -> { portuguese_first }
    )
    call = ->(path) {
      env = Rack::MockRequest.env_for("/")
      env["PATH_INFO"] = path
      app.call(env)
    }

    assert_equal "/hello|pt-br|pt-br", call.("/hello").last.first
    assert_equal "/hello|en|pt-br", call.("/hello/en").last.first, "English now takes its suffix"
    assert_equal [301, "/hello"], call.("/hello/pt-br").then { [_1.first, _1[1]["location"]] }
  end

  test "records the default language for links built later" do
    status, _, body = Crisantemo::Web::LanguageSuffix.new(
      ->(env) { [200, {}, [env[Crisantemo::Web::LanguageSuffix::DEFAULT_ENV_KEY]]] }, languages: -> { LANGUAGES }
    ).call(Rack::MockRequest.env_for("/admin"))

    assert_equal [200, "en"], [status, body.first], "even in the admin area"
  end
end
