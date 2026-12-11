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

  test "previews a chosen image in the 16:10 frame, cropped to fill it" do
    frame = find(".image-frame")
    assert_in_delta 1.6, page.evaluate_script("(r => r.width / r.height)(arguments[0].getBoundingClientRect())", frame), 0.01

    assert_no_field "Image description", visible: true

    attach_file "field-image", UploadHelpers.png(width: 40, height: 10).to_s, make_visible: true

    assert_field "Image description", visible: true
    preview = find("[data-image-preview]")
    assert_match(/\Ablob:/, preview[:src])
    assert page.evaluate_script("arguments[0].complete && arguments[0].naturalWidth > 0", preview),
           "the Content-Security-Policy lets the preview load"
    assert_equal "cover", page.evaluate_script("getComputedStyle(arguments[0]).objectFit", preview)
    assert_selector ".image-frame.has-image", text: "Replace image"
    assert_accessible
  end

  test "counts down the abstract's characters left" do
    find("#field-abstract").send_keys("a" * 10)
    assert_selector ".char-counter", text: "130 characters left"
    assert_no_selector ".char-counter.is-low"

    find("#field-abstract").send_keys("a" * 115)
    assert_selector ".char-counter.is-low", text: "15 characters left"
  end

  test "keeps the lead on one line, turning Enter and pasted line breaks into spaces" do
    lead = find("#field-lead")
    lead.send_keys("One", :enter, "two")
    assert_equal "One two", lead.value

    page.execute_script(<<~'JS', lead)
      arguments[0].value = "Three\nfour\r\nfive";
      arguments[0].dispatchEvent(new Event("input", {bubbles: true}));
    JS
    assert_equal "Three four five", lead.value
  end

  test "grows the text areas with their text" do
    body = find("#field-body")
    before = page.evaluate_script("arguments[0].offsetHeight", body)
    body.send_keys(*(["line", :enter] * 30))

    assert_operator page.evaluate_script("arguments[0].offsetHeight", body), :>, before + 200
  end

  # Box of an element in the page: [left, top, width, height].
  def box(selector) = page.evaluate_script(<<~JS, find(selector, visible: :all))
    (({left, top, width, height}) => [left, top, width, height])(arguments[0].getBoundingClientRect())
  JS

  test "spans the content area, with the abstract and lead beside the image on wide screens" do
    content = box(".admin-content")
    form = box("main form")
    padding = page.evaluate_script("parseFloat(getComputedStyle(document.querySelector('.admin-content')).paddingLeft)")
    assert_in_delta content[2] - (2 * padding), form[2], 1, "the form fills the content area"

    image = box(".image-frame")
    abstract = box("#field-abstract")
    assert_operator image[0] + image[2], :<, abstract[0], "the abstract sits to the right of the image"
    assert_in_delta image[1], abstract[1], 8, "their tops line up"
    assert_operator image[2], :<, form[2] * 0.7, "the image takes only part of the width"

    lead = box("#field-lead")
    assert_operator image[0] + image[2], :<, lead[0], "the lead sits to the right of the image too"
    assert_operator abstract[1] + abstract[3], :<, lead[1], "below the abstract"
    [abstract, lead].each do |field|
      assert_in_delta image[3] / 2, field[3], image[3] * 0.15, "each takes about half the image's height"
    end
    assert_in_delta image[1] + image[3], lead[1] + lead[3], 4, "together they end with the image"
  end

  test "stacks the abstract below the image on narrow screens" do
    resize_to(700)
    image = box(".image-frame")
    abstract = box("#field-abstract")
    assert_operator image[1] + image[3], :<, abstract[1]
    assert_operator abstract[1] + abstract[3], :<, box("#field-lead")[1]
  end

  test "the body opens in the editor and previews the rendered Markdown, read-only, in the same face" do
    body = find("#field-body")
    assert_selector "[role=tab][aria-selected=true]", text: "Edit"
    body.send_keys("Some *text*.")

    click_on "Preview"

    preview = find("#body-panel-preview")
    assert preview.has_css?("em", text: "text")
    assert_no_selector "#field-body", visible: true
    assert_selector "[role=tab][aria-selected=true]", text: "Preview"
    refute preview["contenteditable"], "the preview can't be edited"
    assert_equal page.evaluate_script("getComputedStyle(document.querySelector('#field-body')).fontFamily"),
                 page.evaluate_script("getComputedStyle(arguments[0]).fontFamily", preview)
    assert_accessible

    click_on "Edit"
    assert_equal "Some *text*.", find("#field-body", visible: true).value
  end

  test "moves between the body tabs with the arrow keys" do
    press(find("[role=tab]", text: "Edit"), :right)

    assert_selector "[role=tab][aria-selected=true]", text: "Preview"
    assert_equal "Preview", page.evaluate_script("document.activeElement.textContent")
    press(find("[role=tab]", text: "Preview"), :left)
    assert_selector "[role=tab][aria-selected=true]", text: "Edit"
  end
end
