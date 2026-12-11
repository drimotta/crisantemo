# frozen_string_literal: true

require "test_helper"

class LanguageRepoTest < DBTest
  test "lists every language in position order" do
    create_language("de", name: "Deutsch", enabled: false, position: 2)
    create_language("en", name: "English", position: 0)
    create_language("pt-br", name: "Português", position: 1)

    languages = Hanami.app["repos.language_repo"].all

    assert_equal %w[en pt-br de], languages.map(&:code)
    assert_attributes languages.last, name: "Deutsch", enabled: false
    assert_instance_of Crisantemo::Repos::LanguageRepo::Language, languages.first
  end
end
