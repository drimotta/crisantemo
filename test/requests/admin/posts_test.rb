# frozen_string_literal: true

require "test_helper"

# Drives docs/user-stories/v0.1.0/03-writing-posts.md through the admin UI.
class AdminPostsTest < AdminRequestTest
  setup do
    create_language("pt-br", name: "Português", position: 1)
    Hanami.app["repos.settings_repo"].update(time_zone: "America/Sao_Paulo", image_hosts: ["img.example"])
    sign_in_as_admin
  end

  def admin_posts = Hanami.app["repos.admin_post_repo"]
  def public_post(slug, language: "en") = Hanami.app["repos.post_repo"].find_public(slug:, language:, now: Time.now.utc)

  def create_via_form(slug: "hello", published_at: "2026-03-01T10:00", **fields)
    admin_get "/admin/posts/new"
    submit_form("main form", {"slug" => slug, "published_at" => published_at, "tags" => "ruby",
                              "title" => "Hello", "lead" => "Lead.", "body" => "Body.",
                              "image" => uploaded_png,
                              "image_alt" => "A white chrysanthemum"}.merge(fields))
  end

  def image_path(id) = Hanami.app["content.post_image"].image(admin_posts.find(id).image_data).path

  def post_id = URI(last_response.headers["location"]).path[%r{/admin/posts/(\d+)}, 1].to_i

  test "creates a draft post from the form, converting the date from the site time zone" do
    create_via_form

    assert_equal 302, last_response.status
    detail = admin_posts.find(post_id)
    assert_equal "hello", detail.slug
    assert_equal Time.utc(2026, 3, 1, 13, 0), detail.published_at
    assert_equal :draft, detail.translations["en"].state
    assert_nil public_post("hello")
  end

  test "shows errors and keeps the input" do
    create_via_form(slug: "Bad Slug", title: "", body: "![x](http://evil.example/a.jpg)")

    assert_equal 422, last_response.status
    assert html.at_css("[role=alert]")
    assert_equal "Bad Slug", html.at_css("input[name=slug]")["value"]
    assert_includes html.at_css("textarea[name=body]").text, "evil.example"
    assert_equal "true", html.at_css("input[name=slug]")["aria-invalid"]
  end

  test "the new post form offers the enabled languages, the default one chosen" do
    create_language("de", name: "Deutsch", enabled: false, position: 2)
    admin_get "/admin/posts/new"

    select = html.at_css("main form select[name=language]")
    assert html.at_css("label[for='#{select["id"]}']"), "the language choice is labelled"
    assert_equal [["en", "English"], ["pt-br", "Português"]], select.css("option").map { [_1["value"], _1.text.strip] }
    assert_equal "en", select.at_css("option[selected]")["value"]
  end

  test "writes a new post in another language, keeping the choice when the form fails" do
    create_via_form("language" => "pt-br", "title" => "")
    assert_equal 422, last_response.status
    assert_equal "pt-br", html.at_css("select[name=language] option[selected]")["value"]

    submit_form("main form", "title" => "Olá")
    assert_equal ["pt-br"], admin_posts.find(post_id).translations.keys
  end

  test "the new post form offers an optional image and its alt text" do
    admin_get "/admin/posts/new"

    form = html.at_css("main form")
    assert_equal "multipart/form-data", form["enctype"]
    file = form.at_css("input[type=file][name=image]")
    refute file.key?("required"), "the image is optional"
    assert_equal "image/jpeg,image/png,image/webp,image/avif,image/gif", file["accept"]
    alt = form.at_css("input[name=image_alt]")
    refute alt.key?("required"), "alt text is needed only with an image"
    [file, alt].each { assert html.at_css("label[for='#{_1["id"]}']"), "#{_1["name"]} needs a label" }
  end

  test "the abstract field stops at 140 characters" do
    admin_get "/admin/posts/new"

    assert_equal "140", html.at_css("textarea[name=abstract]")["maxlength"]
    assert_includes html.at_css("main form").text, "140 characters"
  end

  test "saves a post without an image" do
    create_via_form("image" => nil, "image_alt" => "")

    assert_equal 302, last_response.status
    assert_nil admin_posts.find(post_id).image_data
  end

  test "refuses an image without alt text, keeping the other input" do
    create_via_form("image_alt" => "")

    assert_equal 422, last_response.status
    assert_equal "true", html.at_css("input[name=image_alt]")["aria-invalid"]
    assert_equal "Hello", html.at_css("input[name=title]")["value"]
  end

  test "refuses files that are not images" do
    create_via_form("image" => uploaded_fake_png)

    assert_equal 422, last_response.status
    assert_includes html.at_css("[role=alert]").text, "JPEG, PNG, WebP, AVIF or GIF"
  end

  test "keeps an uploaded image when another field fails, so it needn't be chosen again" do
    create_via_form(title: "")
    assert_equal 422, last_response.status
    kept = html.at_css("input[type=hidden][name=image_cache]")["value"]
    refute_empty kept
    assert_includes html.at_css("main form").text, "flower-4x3.png", "names the kept file"

    submit_form("main form", "title" => "Hello")
    assert_equal 302, last_response.status
    assert_match %r{\A/uploads/store/}, image_path(post_id)
  end

  test "the post page's picker knows it has an image, and a translation shows the alt text only with one" do
    create_via_form
    id = post_id
    admin_get "/admin/posts/#{id}"
    assert html.at_css("[data-image-picker][data-has-image]")
    admin_get "/admin/posts/#{id}/en"
    assert html.at_css("input[type=text][name=image_alt]")

    create_via_form(slug: "plain", "image" => nil, "image_alt" => "")
    admin_get "/admin/posts/#{post_id}/en"
    assert_nil html.at_css("input[type=text][name=image_alt]"), "no image, nothing to describe"
  end

  test "the post page edits the post with the new post form, without the language choice" do
    create_via_form
    id = post_id
    admin_get "/admin/posts/#{id}"

    form = html.at_css("form[action='/admin/posts/#{id}']")
    groups = form.css("> .post-editor-group").map { |g| g.css("[name]:not([type=hidden])").map { _1["name"] } }
    assert_equal [%w[title], %w[slug published_at tags], %w[image remove_image image_alt abstract lead], %w[body]],
                 groups, "remove_image: the post has an image"
    assert_equal ["Hello", "hello", "ruby", "Lead.", "Body."],
                 [form.at_css("[name=title]")["value"], form.at_css("[name=slug]")["value"],
                  form.at_css("[name=tags]")["value"], form.at_css("[name=lead]").text, form.at_css("[name=body]").text]
  end

  test "saving the post page saves its details and a new draft of its text together" do
    create_via_form
    id = post_id
    admin_get "/admin/posts/#{id}"
    submit_form("form[action='/admin/posts/#{id}']", "title" => "Hello again", "tags" => "ruby, web")

    assert_equal 302, last_response.status
    detail = admin_posts.find(id)
    assert_equal %w[ruby web], detail.tags
    assert_equal "Hello again", detail.translations["en"].latest.title
  end

  test "the post page edits the language the post was written in when it has no default one" do
    create_via_form("language" => "pt-br", "title" => "Olá")
    id = post_id
    admin_get "/admin/posts/#{id}"
    assert_equal "Olá", html.at_css("form[action='/admin/posts/#{id}'] [name=title]")["value"]

    submit_form("form[action='/admin/posts/#{id}']", "title" => "Olá de novo")
    assert_equal ["pt-br"], admin_posts.find(id).translations.keys
    assert_equal "Olá de novo", admin_posts.find(id).translations["pt-br"].latest.title
  end

  test "the post page keeps the input and shows errors from both halves" do
    create_via_form
    id = post_id
    admin_get "/admin/posts/#{id}"
    submit_form("form[action='/admin/posts/#{id}']", "slug" => "Bad Slug", "title" => "")

    assert_equal 422, last_response.status
    assert_equal "true", html.at_css("input[name=slug]")["aria-invalid"]
    assert_equal "true", html.at_css("input[name=title]")["aria-invalid"]
    assert_equal "Body.", html.at_css("textarea[name=body]").text
  end

  test "the post page publishes its text below the form" do
    create_via_form
    id = post_id
    admin_get "/admin/posts/#{id}"
    submit_form("form[action='/admin/posts/#{id}/en/publish']")

    assert_equal "/admin/posts/#{id}", URI(last_response.headers["location"]).path, "back to the edit page"
    assert_equal :published, admin_posts.find(id).translations["en"].state
  end

  test "unpublishes a post from its page, returning it to draft in every language" do
    create_via_form
    id = post_id
    admin_get "/admin/posts/#{id}"
    refute html.at_css("form[action='/admin/posts/#{id}/unpublish']"), "a draft has nothing to unpublish"
    submit_form("form[action='/admin/posts/#{id}/en/publish']")
    refute_nil public_post("hello")

    admin_get "/admin/posts/#{id}"
    submit_form("form[action='/admin/posts/#{id}/unpublish']")

    assert_equal "/admin/posts/#{id}", URI(last_response.headers["location"]).path
    assert_nil public_post("hello")
    assert_equal :draft, admin_posts.find(id).translations["en"].state
    follow_redirect!
    assert_includes html.at_css(".notice").text, "Unpublished"
    assert html.at_css("form[action='/admin/posts/#{id}/en/publish']"), "it can be published again"
  end

  test "the post page replaces the image, or keeps it when no file is chosen" do
    create_via_form
    id = post_id
    first = image_path(id)

    admin_get "/admin/posts/#{id}"
    assert_equal "multipart/form-data", html.at_css("form[action='/admin/posts/#{id}']")["enctype"]
    assert html.at_css("main img[src='#{first}']"), "shows the current image"
    refute html.at_css("input[name=image]").key?("required"), "a new file is optional once there is one"
    submit_form("form[action='/admin/posts/#{id}']", "tags" => "web")
    assert_equal first, image_path(id)

    admin_get "/admin/posts/#{id}"
    submit_form("form[action='/admin/posts/#{id}']", "image" => uploaded_png(width: 2, height: 2))
    refute_equal first, image_path(id)
  end

  test "the post page removes the image" do
    create_via_form
    id = post_id

    admin_get "/admin/posts/#{id}"
    remove = html.at_css("input[type=checkbox][name=remove_image]")
    assert remove, "offers to remove the image"
    assert html.at_css("label[for='#{remove["id"]}']"), "the checkbox needs a label"
    submit_form("form[action='/admin/posts/#{id}']", "remove_image" => "1")

    assert_equal 302, last_response.status
    assert_nil admin_posts.find(id).image_data
    admin_get "/admin/posts/#{id}"
    refute html.at_css("input[name=remove_image]"), "nothing left to remove"
  end

  test "the translation form keeps the alt text of the latest version" do
    create_via_form
    admin_get "/admin/posts/#{post_id}/en"

    assert_equal "A white chrysanthemum", html.at_css("input[name=image_alt]")["value"]
  end

  test "lists posts with each translation's state" do
    create_via_form
    admin_get "/admin/posts"

    row = html.at_css("main table tbody tr")
    assert_includes row.text, "Hello"
    assert_includes row.text, "en: draft"
  end

  test "publishes a translation, then publishes a minor edit" do
    create_via_form
    id = post_id

    admin_get "/admin/posts/#{id}/en"
    submit_form("form[action='/admin/posts/#{id}/en/publish']")
    assert_equal "Hello", public_post("hello").title

    admin_get "/admin/posts/#{id}/en"
    submit_form("form[action='/admin/posts/#{id}/en']", "body" => "Body, fixed.")
    assert_equal "Body.", public_post("hello").body, "saving makes a draft"

    admin_get "/admin/posts/#{id}/en"
    assert_includes html.at_css("main").text, "unpublished changes"
    submit_form("form[action='/admin/posts/#{id}/en/publish']", "minor" => "1")
    assert_equal "Body, fixed.", public_post("hello").body
    assert_nil public_post("hello").edited_at
  end

  test "adds a translation in another language" do
    create_via_form
    id = post_id

    admin_get "/admin/posts/#{id}"
    assert html.at_css("a[href='/admin/posts/#{id}/pt-br']"), "offers missing languages"

    admin_get "/admin/posts/#{id}/pt-br"
    submit_form("form[action='/admin/posts/#{id}/pt-br']", "title" => "Olá", "body" => "Corpo.",
                                                               "image_alt" => "Um crisântemo branco")
    assert_equal :draft, admin_posts.find(id).translations["pt-br"].state
  end

  test "previews the latest draft as the public page, only when signed in" do
    create_via_form(body: "Some **draft** text.")
    id = post_id

    admin_get "/admin/posts/#{id}/en/preview"
    assert_equal 200, last_response.status
    assert_includes html.at_css("main article").inner_html, "<strong>draft</strong>"
    assert_equal "noindex, nofollow", html.at_css("meta[name=robots]")["content"]

    clear_cookies
    admin_get "/admin/posts/#{id}/en/preview"
    assert_equal 302, last_response.status
  end

  test "shows the version history and restores an old version as a new draft" do
    create_via_form
    id = post_id
    admin_get "/admin/posts/#{id}/en"
    submit_form("form[action='/admin/posts/#{id}/en']", "body" => "Second.")

    admin_get "/admin/posts/#{id}/en"
    versions = html.css("table.versions tbody tr")
    assert_equal 2, versions.size
    oldest = admin_posts.find(id).translations["en"].versions.last

    admin_get "/admin/versions/#{oldest.id}"
    assert_includes html.at_css("main").text, "Body."
    submit_form("form[action='/admin/versions/#{oldest.id}/restore']")

    assert_equal 3, admin_posts.find(id).translations["en"].versions.size
    assert_equal "Body.", admin_posts.find(id).translations["en"].latest.body
  end

  test "changes the slug, keeping the old one as a redirect" do
    create_via_form
    id = post_id
    admin_get "/admin/posts/#{id}/en"
    submit_form("form[action='/admin/posts/#{id}/en/publish']")

    admin_get "/admin/posts/#{id}"
    submit_form("form[action='/admin/posts/#{id}']", "slug" => "hi")

    assert_equal "hi", public_post("hello").slug
  end

  test "soft-deletes and restores a post" do
    create_via_form
    id = post_id
    admin_get "/admin/posts/#{id}/en"
    submit_form("form[action='/admin/posts/#{id}/en/publish']")

    admin_get "/admin/posts/#{id}"
    submit_form("form[action='/admin/posts/#{id}/delete']")
    assert_nil public_post("hello")

    admin_get "/admin/posts"
    assert_includes html.at_css("section.deleted").text, "Hello"

    admin_get "/admin/posts/#{id}"
    submit_form("form[action='/admin/posts/#{id}/restore']")
    refute_nil public_post("hello")
  end

  test "marks scheduled posts" do
    create_via_form(published_at: "2099-01-01T09:00")
    id = post_id
    admin_get "/admin/posts/#{id}/en"
    submit_form("form[action='/admin/posts/#{id}/en/publish']")

    admin_get "/admin/posts"
    assert_includes html.at_css("main table tbody tr").text, "scheduled"
  end
end
