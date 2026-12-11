# frozen_string_literal: true

require "rack/mock"

# Drives docs/user-stories/v0.1.0/05-reading.md (LANGUAGE IN THE URL).
RSpec.describe Crisantemo::Web::LanguageSuffix do
  let(:languages) do
    [
      Crisantemo::Repos::LanguageRepo::Language.new(code: "en", name: "English", enabled: true, position: 0),
      Crisantemo::Repos::LanguageRepo::Language.new(code: "pt-br", name: "Português", enabled: true, position: 1),
      Crisantemo::Repos::LanguageRepo::Language.new(code: "de", name: "Deutsch", enabled: false, position: 2)
    ]
  end

  # Echoes what the downstream app sees, so specs can assert on it.
  let(:inner) do
    ->(env) { [200, {}, ["#{env["PATH_INFO"]}|#{env[described_class::ENV_KEY]}"]] }
  end

  let(:middleware) { described_class.new(inner, languages: -> { languages }) }

  def get(path, script_name: "", query: nil)
    env = Rack::MockRequest.env_for("/", "QUERY_STRING" => query.to_s)
    # Set directly: env_for would parse a path like "//host/x" as a URL.
    env["PATH_INFO"] = path
    env["SCRIPT_NAME"] = script_name
    middleware.call(env)
  end

  it "passes paths without a language suffix through in English" do
    expect(get("/some-theme").last.first).to eq("/some-theme|en")
    expect(get("/").last.first).to eq("/|en")
  end

  it "strips an enabled language suffix and records the language" do
    expect(get("/some-theme/pt-br").last.first).to eq("/some-theme|pt-br")
    expect(get("/pt-br").last.first).to eq("/|pt-br")
    expect(get("/archive/2026/01/pt-br").last.first).to eq("/archive/2026/01|pt-br")
  end

  it "redirects the English suffix to the URL without one, keeping mount path and query" do
    status, headers, = get("/some-theme/en", script_name: "/blog", query: "page=2")

    expect(status).to eq(301)
    expect(headers["location"]).to eq("/blog/some-theme?page=2")
    expect(get("/en", script_name: "/blog")[1]["location"]).to eq("/blog/")
  end

  it "never redirects to another host" do
    expect(get("//evil.example/en")[1]["location"]).to eq("/evil.example")
    expect(get("/\\evil.example/en")[1]["location"]).not_to start_with("/\\")
  end

  it "answers 404 for a disabled language" do
    expect(get("/some-theme/de").first).to eq(404)
  end

  it "leaves unknown trailing segments alone" do
    expect(get("/some-theme/fr").last.first).to eq("/some-theme/fr|en")
  end

  it "ignores the admin area" do
    expect(get("/admin/pt-br").last.first).to eq("/admin/pt-br|en")
  end
end
