# frozen_string_literal: true

# Drives docs/user-stories/v0.1.0/05-reading.md (ARCHIVES).
RSpec.describe "Archives", :db, type: :request do
  before do
    create_language("en", name: "English")
    create_language("pt-br", name: "Português", position: 1)
  end

  def html = Nokogiri::HTML5(last_response.body)
  def titles = html.css("main article h2 a").map(&:text)

  describe "month archive" do
    it "lists that month's posts under a localized heading" do
      create_post(slug: "march", published_at: Time.utc(2026, 3, 10),
                  translations: {"en" => {title: "March"}, "pt-br" => {title: "Março"}})
      create_post(slug: "april", published_at: Time.utc(2026, 4, 1))

      get "/archive/2026/03"
      expect(last_response.status).to eq(200)
      expect(titles).to eq(%w[March])
      expect(html.at_css("main h1").text).to eq("March 2026")

      get "/archive/2026/03/pt-br"
      expect(titles).to eq(%w[Março])
      expect(html.at_css("main h1").text).to eq("março de 2026")
      expect(html.at_css("link[rel=canonical]")["href"]).to eq("http://example.org/archive/2026/03/pt-br")
    end

    it "paginates like the index" do
      11.times { |i| create_post(slug: "p#{i}", published_at: Time.utc(2026, 3, i + 1)) }

      get "/archive/2026/03"
      expect(html.at_css("a[rel=next]")["href"]).to eq("/archive/2026/03?page=2")

      get "/archive/2026/03?page=2"
      expect(titles.size).to eq(1)
    end

    it "answers 404 for invalid or empty months" do
      create_post(slug: "march", published_at: Time.utc(2026, 3, 10))

      %w[/archive/2026/13 /archive/2026/3 /archive/26/03 /archive/2026/02 /archive/2026/03?page=2]
        .each do |path|
          get path
          expect(last_response.status).to eq(404), path
        end
    end
  end

  describe "tag archive" do
    it "lists the tag's posts under its name in the current language" do
      create_post(slug: "a", translations: {"en" => {title: "A"}, "pt-br" => {title: "A pt"}},
                  tags: [{slug: "ruby", names: {"en" => "Ruby", "pt-br" => "Rubi"}}])
      create_post(slug: "b", translations: {"en" => {title: "B"}})

      get "/tags/ruby"
      expect(titles).to eq(%w[A])
      expect(html.at_css("main h1").text).to eq("Ruby")

      get "/tags/ruby/pt-br"
      expect(titles).to eq(["A pt"])
      expect(html.at_css("main h1").text).to eq("Rubi")
    end

    it "answers 404 for unknown tags and tags with no public posts in the language" do
      create_post(slug: "a", translations: {"en" => {}}, tags: %w[ruby])

      %w[/tags/missing /tags/ruby/pt-br].each do |path|
        get path
        expect(last_response.status).to eq(404), path
      end
    end
  end
end
