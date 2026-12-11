# frozen_string_literal: true

require "test_helper"

# Drives the image rules in docs/DESCRIPTION.md (Content format) and
# 10-security.md (image URLs): https only, allowed hosts, alt text.
class ImageCheckTest < Hanami::Minitest::Test
  def check(body, hosts: ["img.example"]) = Crisantemo::Content::ImageCheck.new.call(body, allowed_hosts: hosts)

  test "accepts https images from allowed hosts with alt text" do
    assert_empty check("![A flower](https://img.example/a.jpg)\n\ntext ![B](https://img.example/b.png)")
  end

  test "rejects other schemes" do
    %w[http://img.example/a.jpg data:image/png;base64,AAAA javascript:alert(1) /relative.jpg].each do |url|
      problems = check("![x](#{url})")
      assert_equal 1, problems.size, url
      assert_includes problems.first, "https", url
    end
  end

  test "rejects hosts outside the allowlist" do
    problems = check("![x](https://evil.example/a.jpg)")

    assert_equal ["Image https://evil.example/a.jpg: evil.example is not an allowed image host"], problems
  end

  test "rejects images without alt text" do
    problems = check("![](https://img.example/a.jpg)\n\n![  ](https://img.example/b.jpg)")

    assert_equal 2, problems.size
    assert problems.all? { _1.include?("alt text") }
  end

  test "ignores text that only looks like an image inside code" do
    assert_empty check("`![x](http://no)`\n\n```\n![x](http://no)\n```")
  end
end
