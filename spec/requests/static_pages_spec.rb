# frozen_string_literal: true

# Drives docs/user-stories/v0.1.0/04-static-pages.md (READING STATIC PAGES).
RSpec.describe "Static pages", :db, type: :request do
  before do
    create_language("en", name: "English")
    create_language("pt-br", name: "Português", position: 1)
  end

  def html = Nokogiri::HTML5(last_response.body)

  it "shows title, lead and body, without date or tags" do
    create_page(slug: "about", translations: {"en" => {title: "About", lead: "Who.", body: "I *write*."}})

    get "/about"

    expect(last_response.status).to eq(200)
    article = html.at_css("main article")
    expect(article.at_css("h1").text).to eq("About")
    expect(article.text).to include("Who.")
    expect(article.inner_html).to include("<em>write</em>")
    expect(article.at_css("time")).to be_nil
    expect(article.at_css("a[rel=tag]")).to be_nil
    expect(html.at_css("title").text).to start_with("About")
  end

  it "shows the requested translation" do
    create_page(slug: "about", translations: {"en" => {title: "About"}, "pt-br" => {title: "Sobre"}})

    get "/about/pt-br"

    expect(html.at_css("main article h1").text).to eq("Sobre")
    expect(html.at_css(".notice")).to be_nil
  end

  it "falls back to English with a notice" do
    create_page(slug: "about", translations: {"en" => {title: "About"}})

    get "/about/pt-br"

    expect(html.at_css("main article")["lang"]).to eq("en")
    expect(html.at_css(".notice").text).to include("Português")
    expect(html.at_css("link[rel=canonical]")["href"]).to eq("http://example.org/about")
  end

  it "answers 404 when the page is soft-deleted" do
    create_page(slug: "gone", deleted_at: Time.utc(2026, 1, 1))

    get "/gone"

    expect(last_response.status).to eq(404)
  end

  it "keeps serving posts at their slugs" do
    create_page(slug: "about")
    create_post(slug: "hello", translations: {"en" => {title: "Hello"}})

    get "/hello"

    expect(html.at_css("main article h1").text).to eq("Hello")
  end
end
