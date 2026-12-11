# frozen_string_literal: true

# Drives docs/user-stories/v0.1.0/02-site-settings.md (read side).
RSpec.describe Crisantemo::Repos::SettingsRepo, :db do
  subject(:repo) { Hanami.app["repos.settings_repo"] }

  describe "#site" do
    it "has sensible defaults when nothing is configured" do
      site = repo.site

      expect(site.title("en")).to eq("Crisantemo")
      expect(site.description("en")).to eq("")
      expect(site.time_zone).to eq("UTC")
      expect(site.favicon_url).to be_nil
      expect(site.copyright_holder).to eq("")
      expect(site.license).to eq("")
      expect(site.image_hosts).to eq([])
      expect(site.error_page_ids).to eq({})
      expect(site.sidebar_components.map { [_1.key, _1.visible] })
        .to eq([["languages", true], ["links", true], ["months", true], ["tags", true], ["search", true]])
    end

    it "translates title and description, falling back to English" do
      repo.update(title: {"en" => "Blog", "pt-br" => "Blogue"}, description: {"en" => "About things"})

      site = repo.site
      expect(site.title("pt-br")).to eq("Blogue")
      expect(site.title("de")).to eq("Blog")
      expect(site.description("pt-br")).to eq("About things")
    end

    it "stores scalar and list settings" do
      repo.update(time_zone: "America/Sao_Paulo", favicon_url: "https://img.example/f.ico",
                  copyright_holder: "Me", license: "CC BY 4.0",
                  image_hosts: ["img.example", "cdn.example"],
                  error_page_ids: {"404" => 3, "500" => 4})

      site = repo.site
      expect(site).to have_attributes(time_zone: "America/Sao_Paulo", favicon_url: "https://img.example/f.ico",
                                      copyright_holder: "Me", license: "CC BY 4.0",
                                      image_hosts: ["img.example", "cdn.example"])
      expect(site.error_page_ids).to eq({404 => 3, 500 => 4})
    end

    it "keeps the sidebar order and visibility, adding components it doesn't know yet" do
      repo.update(sidebar_components: [{key: "search", visible: true}, {key: "tags", visible: false}])

      expect(repo.site.sidebar_components.map { [_1.key, _1.visible] })
        .to eq([["search", true], ["tags", false], ["languages", true], ["links", true], ["months", true]])
    end

    it "rejects unknown sidebar components and invalid time zones" do
      expect { repo.update(sidebar_components: [{key: "ads", visible: true}]) }
        .to raise_error(ArgumentError, /ads/)
      expect { repo.update(time_zone: "Mars/Olympus") }.to raise_error(ArgumentError, /time zone/)
    end
  end

  describe "#local_time" do
    it "converts a UTC time to the site time zone" do
      repo.update(time_zone: "America/Sao_Paulo")

      local = repo.site.local_time(Time.utc(2026, 3, 1, 2, 0))

      expect([local.year, local.month, local.day, local.hour]).to eq([2026, 2, 28, 23])
    end
  end
end
