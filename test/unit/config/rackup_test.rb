# frozen_string_literal: true

require "test_helper"
require "rack/builder"
require "rack/mock"

# The app can be served under a path behind a reverse proxy (nginx can't
# pass SCRIPT_NAME to Puma), set with CRISANTEMO_MOUNT_PATH.
class RackupTest < DBTest
  def app_with_mount(path)
    previous = ENV["CRISANTEMO_MOUNT_PATH"]
    ENV["CRISANTEMO_MOUNT_PATH"] = path
    Rack::Builder.parse_file(File.expand_path("../../../config.ru", __dir__))
  ensure
    ENV["CRISANTEMO_MOUNT_PATH"] = previous
  end

  def get(app, path) = Rack::MockRequest.new(app).get(path)

  setup { create_language("en", name: "English") }

  test "serves the app at the root when no mount path is set" do
    app = app_with_mount(nil)

    assert_equal 200, get(app, "/robots.txt").status
  end

  test "serves the app under the mount path, which links include" do
    app = app_with_mount("/blog/")

    response = get(app, "/blog/robots.txt")
    assert_equal 200, response.status
    assert_includes response.body, "Disallow: /blog/admin"
    assert_equal 404, get(app, "/robots.txt").status
  end
end
