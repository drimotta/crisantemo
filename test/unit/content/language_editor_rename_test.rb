# frozen_string_literal: true

require "test_helper"

# LanguageEditor#update renaming languages: names are edited in the same
# form that orders and enables them, and a bad name saves nothing.
class LanguageEditorRenameTest < DBTest
  def setup
    super
    create_language("en", name: "English")
    create_language("pt-br", name: "Português", position: 1)
    @editor = Crisantemo::Content::LanguageEditor.new
  end

  def languages = Hanami.app["repos.language_repo"].all

  def states(**names)
    {"en" => {enabled: true, position: 1, name: names.fetch(:en, "English")},
     "pt-br" => {enabled: true, position: 2, name: names.fetch(:pt_br, "Português")}}
  end

  test "renames languages, trimming the names" do
    assert @editor.update(states(en: "  Inglês ", pt_br: "Português do Brasil")).success?

    assert_equal ["Inglês", "Português do Brasil"], languages.map(&:name)
  end

  test "a state without a name keeps the language's name" do
    @editor.update({"en" => {enabled: true, position: 1}})

    assert_equal "English", languages.first.name
  end

  test "a blank or too long name fails, and nothing is saved" do
    result = @editor.update({"en" => {enabled: true, position: 5, name: " "},
                             "pt-br" => {enabled: false, position: 0, name: "x" * 51}})

    assert result.failure?
    assert_equal({"en" => ["must be filled"], "pt-br" => ["must be at most 50 characters"]}, result.failure)
    assert_equal [["en", "English", true], ["pt-br", "Português", true]],
                 languages.map { [_1.code, _1.name, _1.enabled] }
  end
end
