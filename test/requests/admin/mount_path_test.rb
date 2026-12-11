# frozen_string_literal: true

require "test_helper"

# The admin works when the app is mounted under a path (CRISANTEMO_MOUNT_PATH
# behind nginx): its scripts and stylesheet load from under that path too.
class AdminMountPathTest < AdminRequestTest
  MOUNT = {"SCRIPT_NAME" => "/blog"}.freeze

  def asset_urls
    html.css("script[src]").map { _1["src"] } + html.css("link[rel=stylesheet]").map { _1["href"] }
  end

  def assert_assets_under_mount_path
    refute_empty asset_urls
    asset_urls.each { assert _1.start_with?("/blog/assets/"), "#{_1} is outside the mount path" }
  end

  test "the sign-in page loads its assets from under the mount path" do
    admin_get "/admin/sign-in", {}, MOUNT

    assert_assets_under_mount_path
  end

  test "signed-in admin pages load their assets from under the mount path" do
    # Signed in without the mount path: Rack::Test matches cookie paths
    # against the request path (/admin), not SCRIPT_NAME + path.
    sign_in_as_admin
    admin_get "/admin", {}, MOUNT

    assert_equal 200, last_response.status
    assert_assets_under_mount_path
  end
end
