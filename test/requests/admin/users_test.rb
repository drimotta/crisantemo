# frozen_string_literal: true

require "test_helper"

# Drives docs/user-stories/v0.1.0/01-admin-access.md (USER MANAGEMENT).
class AdminUsersTest < AdminRequestTest
  def users = Hanami.app["auth.users"]

  setup { sign_in_as_admin }

  test "lists users" do
    create_admin(email: "bob@example.com", name: "Bob")

    admin_get "/admin/users"

    assert_equal 200, last_response.status
    assert_equal %w[Ada Bob], html.css("main table tbody tr td:first-child").map { _1.text.strip }
  end

  test "creates a user" do
    admin_get "/admin/users/new"
    submit_form("main form", "display_name" => "Bob", "email" => "bob@example.com", "password" => "bob's long password")

    assert_equal 302, last_response.status
    refute_nil users.authenticate("bob@example.com", "bob's long password")
  end

  test "shows validation errors next to the fields" do
    admin_get "/admin/users/new"
    submit_form("main form", "display_name" => "", "email" => "nope", "password" => "short")

    assert_equal 422, last_response.status
    assert html.at_css("[role=alert]")
    email = html.at_css("input[name=email]")
    assert_equal "true", email["aria-invalid"]
    assert_includes html.at_css("##{email["aria-describedby"]}").text, "valid email"
    assert_equal "nope", email["value"], "input is kept"
    assert_nil html.at_css("input[name=password]")["value"], "passwords are never echoed back"
  end

  test "edits a user, keeping the password when left blank" do
    bob = create_admin(email: "bob@example.com", name: "Bob")

    admin_get "/admin/users/#{bob.id}/edit"
    submit_form("main form", "display_name" => "Robert", "password" => "")

    assert_equal 302, last_response.status
    assert_equal "Robert", users.find(bob.id).display_name
    refute_nil users.authenticate("bob@example.com", PASSWORD)
  end

  test "deletes a user" do
    bob = create_admin(email: "bob@example.com", name: "Bob")

    admin_get "/admin/users"
    submit_form("form[action='/admin/users/#{bob.id}/delete']")

    assert_equal 302, last_response.status
    assert_nil users.find(bob.id)
  end

  test "refuses to delete the last user" do
    me = users.all.first

    admin_get "/admin/users"
    submit_form("form[action='/admin/users/#{me.id}/delete']")
    follow_redirect!

    refute_nil users.find(me.id)
    assert_includes html.at_css("[role=alert]").text, "last user"
  end
end
