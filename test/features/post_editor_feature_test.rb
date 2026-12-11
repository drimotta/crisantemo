# frozen_string_literal: true

require "test_helper"

# Drives the post editor's scripted fields
# (docs/user-stories/v0.1.0/03-writing-posts.md) in a real browser: the tag
# picker, the image picker, the abstract's counter, the single-line lead
# and the body's Edit / Preview tabs. Their server-rendered markup is
# checked in test/requests/admin/post_form_layout_test.rb.
class PostEditorFeatureTest < FeatureTest
  setup do
    create_language("en", name: "English")
    create_post(slug: "old", tags: %w[ruby ruby-on-rails crystal])
    sign_in_as_admin
    visit "/admin/posts/new"
  end

  def admin_posts = Hanami.app["repos.admin_post_repo"]

  def tags_value = find("input[name=tags]", visible: :all).value
  def tag_input = find("#field-tags-input")
  def chips = all(".tag-chip").map { _1.find(".tag-chip-label").text }
  def suggestions = all("#field-tags-suggestions [role=option]").map(&:text)

  # Counts the browser's requests for tag suggestions from now on.
  def count_suggestion_requests
    page.execute_script(<<~JS)
      window.suggestionRequests = 0;
      const original = window.fetch;
      window.fetch = (url, ...rest) => {
        if (String(url).includes("/admin/tags/suggestions")) window.suggestionRequests++;
        return original(url, ...rest);
      };
    JS
  end

  test "suggests existing tags as the admin types, asking the server once per pause" do
    count_suggestion_requests
    tag_input.send_keys("r", "u", "b")

    assert_selector "[role=option]", count: 3
    assert_equal ["ruby", "ruby-on-rails", "Create “rub”"], suggestions
    assert_equal 1, page.evaluate_script("window.suggestionRequests"), "typing quickly sends one request"
    assert_equal "true", tag_input["aria-expanded"]
  end

  test "picks a suggestion as a badge, by click or keyboard" do
    tag_input.send_keys("rub")
    assert_selector "[role=option]", text: "ruby-on-rails"
    find("[role=option]", text: "ruby-on-rails").click

    assert_equal %w[ruby-on-rails], chips
    assert_equal "ruby-on-rails", tags_value
    assert_equal "", tag_input.value

    tag_input.send_keys("cry")
    assert_selector "[role=option]", text: "crystal"
    tag_input.send_keys(:down, :enter)

    assert_equal %w[ruby-on-rails crystal], chips
    assert_equal "ruby-on-rails, crystal", tags_value
  end

  test "a space or comma adds what was typed, existing or new, hyphenating composite names" do
    tag_input.send_keys("ruby ")
    tag_input.send_keys("Web Design", ",")

    assert_equal %w[ruby web], chips.first(2)
    tag_input.send_keys("web-design ")
    assert_equal %w[ruby web design web-design], chips
    assert_selector ".tag-chip.is-new", text: "web-design"
    assert_no_selector ".tag-chip.is-new", text: "ruby"
  end

  test "removes a badge with its x button or Backspace, and ignores duplicates" do
    tag_input.send_keys("ruby ", "crystal ", "ruby ")
    assert_equal %w[ruby crystal], chips

    find(".tag-chip", text: "ruby").find("button").click
    assert_equal %w[crystal], chips
    assert_equal "crystal", tags_value
    assert_equal "Remove tag crystal", find(".tag-chip button")["aria-label"]

    tag_input.send_keys(:backspace)
    assert_empty chips
    assert_equal "", tags_value
  end

  test "saves the badges as the post's tags" do
    fill_in "Title", with: "Hello"
    fill_in "Slug", with: "hello"
    tag_input.send_keys("ruby ", "new-tag ")
    click_button "Save draft"

    assert_text "Translations"
    id = Hanami.app["relations.slugs"].where(slug: "hello").one[:post_id]
    assert_equal %w[new-tag ruby], admin_posts.find(id).tags
  end
end
