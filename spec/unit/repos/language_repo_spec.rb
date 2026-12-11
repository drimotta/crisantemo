# frozen_string_literal: true

RSpec.describe Crisantemo::Repos::LanguageRepo, :db do
  subject(:repo) { Hanami.app["repos.language_repo"] }

  it "lists every language in position order" do
    create_language("de", name: "Deutsch", enabled: false, position: 2)
    create_language("en", name: "English", position: 0)
    create_language("pt-br", name: "Português", position: 1)

    languages = repo.all

    expect(languages.map(&:code)).to eq(%w[en pt-br de])
    expect(languages.last).to have_attributes(name: "Deutsch", enabled: false)
    expect(languages.first).to be_a(described_class::Language)
  end
end
