# frozen_string_literal: true

# Drives docs/user-stories/v0.1.0/05-reading.md end to end: language in the
# URL, the index, and the post page.
RSpec.describe "Reading", :db, type: :request do
  before do
    create_language("en", name: "English", position: 0)
    create_language("pt-br", name: "Português", position: 1)
    create_language("de", name: "Deutsch", enabled: false, position: 2)
  end

  def html = Nokogiri::HTML5(last_response.body)

  describe "index" do
    it "lists English posts with title, date, tags and excerpt" do
      create_post(slug: "hello", published_at: Time.utc(2026, 3, 14),
                  translations: {"en" => {title: "Hello", body: "# H\n\nFirst *para*.\n\nSecond."}},
                  tags: [{slug: "ruby", names: {"en" => "Ruby"}}])

      get "/"

      expect(last_response.status).to eq(200)
      expect(html.at_css("html")["lang"]).to eq("en")
      entry = html.at_css("main article")
      expect(entry.at_css("h2 a")["href"]).to eq("/hello")
      expect(entry.at_css("h2 a").text).to eq("Hello")
      expect(entry.at_css("time")["datetime"]).to eq("2026-03-14")
      expect(entry.at_css("time").text).to eq("March 14, 2026")
      expect(entry.at_css("a[rel=tag]")["href"]).to eq("/tags/ruby")
      expect(entry.text).to include("First para.")
      expect(entry.text).not_to include("Second.")
    end

    it "lists posts in the language from the URL, with links in that language" do
      create_post(slug: "ola", published_at: Time.utc(2026, 3, 14),
                  translations: {"en" => {title: "Hello"}, "pt-br" => {title: "Olá", abstract: "Resumo"}})
      create_post(slug: "english-only")

      get "/pt-br"

      expect(html.at_css("html")["lang"]).to eq("pt-br")
      expect(html.css("main article h2 a").map { [_1["href"], _1.text] }).to eq([["/ola/pt-br", "Olá"]])
      expect(html.at_css("main article").text).to include("Resumo")
      expect(html.at_css("main article time").text).to eq("14 de março de 2026")
    end

    it "paginates with ?page=N and answers 404 past the last page" do
      11.times { |i| create_post(slug: "p#{i}", published_at: Time.utc(2026, 1, i + 1)) }

      get "/"
      expect(html.css("main article").size).to eq(10)
      expect(html.at_css("a[rel=next]")["href"]).to eq("/?page=2")

      get "/pt-br?page=1"
      expect(last_response.status).to eq(200)

      get "/?page=2"
      expect(html.css("main article h2 a").map(&:text)).to eq(["Title en"])
      expect(html.at_css("a[rel=prev]")["href"]).to eq("/")

      %w[3 0 -1 abc].each do |page|
        get "/?page=#{page}"
        expect(last_response.status).to eq(404), "page=#{page}"
      end
    end

    it "builds links under the mount path set by the HTTP server" do
      create_post(slug: "hello")

      get "/pt-br", {}, {"SCRIPT_NAME" => "/blog"}
      get "/", {}, {"SCRIPT_NAME" => "/blog"}

      expect(html.at_css("main article h2 a")["href"]).to eq("/blog/hello")
    end
  end

  describe "post page" do
    it "shows title, date, tags, lead and rendered body, but not the abstract" do
      create_post(slug: "hello", published_at: Time.utc(2026, 3, 14),
                  translations: {"en" => {title: "Hello", abstract: "Summary", lead: "The lead.",
                                          body: "Some **bold** text.\n\n<script>alert(1)</script>"}},
                  tags: [{slug: "ruby", names: {"en" => "Ruby"}}])

      get "/hello"

      expect(last_response.status).to eq(200)
      article = html.at_css("main article")
      expect(article.at_css("h1").text).to eq("Hello")
      expect(article.at_css("time").text).to eq("March 14, 2026")
      expect(article.at_css("a[rel=tag]").text).to eq("Ruby")
      expect(article.text).to include("The lead.")
      expect(article.inner_html).to include("<strong>bold</strong>")
      expect(last_response.body).not_to include("Summary")
      expect(last_response.body).not_to include("<script>alert")
    end

    it "uses the post title in the page title" do
      create_post(slug: "hello", translations: {"en" => {title: "Hello & bye"}})

      get "/hello"

      expect(html.at_css("title").text).to start_with("Hello & bye")
    end

    it "shows the edit note after a non-minor edit" do
      create_post(slug: "hello", published_at: Time.utc(2026, 1, 1),
                  translations: {"en" => {edits: [{published_at: Time.utc(2026, 2, 3)}]}})

      get "/hello"

      expect(html.at_css("main article .edited time")["datetime"]).to eq("2026-02-03")
      expect(html.at_css("main article .edited").text).to include("February 3, 2026")
    end

    it "has no edit note otherwise" do
      create_post(slug: "hello")

      get "/hello"

      expect(html.at_css(".edited")).to be_nil
    end

    it "falls back to English with a notice and an English canonical URL" do
      create_post(slug: "hello", translations: {"en" => {title: "Hello"}})

      get "/hello/pt-br"

      expect(last_response.status).to eq(200)
      expect(html.at_css("html")["lang"]).to eq("pt-br")
      expect(html.at_css("main article")["lang"]).to eq("en")
      expect(html.at_css("main article h1").text).to eq("Hello")
      expect(html.at_css(".notice").text).to include("Português")
      expect(html.at_css("link[rel=canonical]")["href"]).to eq("http://example.org/hello")
    end

    it "points the canonical URL at itself when the translation exists" do
      create_post(slug: "hello", translations: {"en" => {}, "pt-br" => {}})

      get "/hello/pt-br"

      expect(html.at_css(".notice")).to be_nil
      expect(html.at_css("link[rel=canonical]")["href"]).to eq("http://example.org/hello/pt-br")
    end

    it "answers 404 for drafts, deleted, scheduled and unknown posts" do
      create_post(slug: "draft", translations: {"en" => {published: false}})
      create_post(slug: "deleted", deleted_at: Time.utc(2026, 1, 2))
      create_post(slug: "scheduled", published_at: Time.now.utc + 3600)

      %w[/draft /deleted /scheduled /missing /hello/de].each do |path|
        get path
        expect(last_response.status).to eq(404), path
      end
    end

    it "redirects old slugs to the current one, keeping the language" do
      create_post(slug: "current", old_slugs: %w[old], translations: {"en" => {}, "pt-br" => {}})

      get "/old/pt-br", {}, {"SCRIPT_NAME" => "/blog"}

      expect(last_response.status).to eq(301)
      expect(last_response.headers["location"]).to eq("/blog/current/pt-br")
    end

    it "redirects the /en suffix to the bare URL" do
      create_post(slug: "hello")

      get "/hello/en"

      expect(last_response.status).to eq(301)
      expect(last_response.headers["location"]).to eq("/hello")
    end
  end
end
