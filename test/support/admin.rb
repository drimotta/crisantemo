# frozen_string_literal: true

require_relative "db"

# Base class for admin request tests. Requests go over https so the Secure
# session cookie round-trips in Rack::Test's cookie jar.
class AdminRequestTest < RequestTest
  BASE = "https://example.org"
  PASSWORD = "a long passphrase"

  def setup
    super
    create_language("en", name: "English")
  end

  def admin_get(path, params = {}, env = {}) = get("#{BASE}#{path}", params, env)
  def admin_post(path, params = {}, env = {}) = post("#{BASE}#{path}", params, env)

  # Creates an admin user.
  def create_admin(email: "ada@example.com", name: "Ada")
    Hanami.app["auth.users"].create(display_name: name, email:, password: PASSWORD).value!
  end

  # The CSRF token of the form on the last page.
  def csrf_token = html.at_css("input[name=_csrf]")&.[]("value")

  # Signs in through the form, as a browser would.
  def sign_in(email: "ada@example.com", password: PASSWORD)
    admin_get "/admin/sign-in"
    admin_post "/admin/sign-in", email:, password:, _csrf: csrf_token
  end

  # Signs in and lands on the dashboard.
  def sign_in_as_admin
    create_admin
    sign_in
    follow_redirect!
  end

  # Checks the last page's reorderable list (admin/reorder.js, built from
  # the admin/shared reorder partials): a live region for moves, the items
  # in order, and in each a labelled position field numbered 1..n (what
  # orders the items without scripts) and hidden Move up / Move down
  # buttons named after the item.
  #
  # @param labels [Array<String>] the items' data-label, in order
  # @param positions [Array<String>] the items' position field names, in order
  # @return [Array<Nokogiri::XML::Element>] the items, for further checks
  def assert_reorderable_list(labels, positions:)
    list = html.at_css("[data-reorder]")
    assert list, "the items sit in a reorderable list"
    status = html.at_css("##{list["data-reorder-status"]}")
    assert_equal "status", status&.[]("role"), "moves are announced in a live region"
    items = list.css("[data-reorder-item]")
    assert_equal labels, items.map { _1["data-label"] }

    items.zip(positions).each_with_index do |(item, name), index|
      label = item["data-label"]
      position = item.at_css("[data-position-field] input[type=number][name='#{name}']")
      assert_equal (index + 1).to_s, position&.[]("value"), "the numbers order #{label} without scripts"
      assert html.at_css("label[for='#{position["id"]}']"), "position of #{label} is labelled"
      # The script reveals the buttons; they start hidden so no-JS users never see dead controls.
      %w[up down].each do |direction|
        button = item.at_css("button[type=button][data-move=#{direction}]")
        assert button&.key?("hidden"), "#{label} has a hidden Move #{direction} button"
        assert_includes button.text, "Move #{label} #{direction}"
      end
    end
    items
  end

  # Checks a labelled on/off switch (admin/shared/_switch) in `scope`.
  #
  # @param scope [Nokogiri::XML::Node] where to look, e.g. a list item
  # @param name [String] the checkbox's name
  # @param checked [Boolean]
  # @param disabled [Boolean]
  # @return [void]
  def assert_switch(scope, name, checked:, disabled: false)
    switch = scope.at_css("input[type=checkbox][role=switch].switch[name='#{name}']")
    assert switch, "a switch named #{name}"
    assert html.at_css("label[for='#{switch["id"]}']"), "the #{name} switch is labelled"
    assert_equal checked, switch.key?("checked"), "#{name} is #{checked ? "on" : "off"}"
    assert_equal disabled, switch.key?("disabled"), "#{name} is #{disabled ? "" : "not "}locked"
  end

  # Submits a form found on the last page, filling the given fields.
  #
  # @param selector [String] CSS selector of the form
  # @param fields [Hash] field name => value, overriding the form's values;
  #   nil leaves the field out (unticks a checkbox)
  def submit_form(selector = "main form", fields = {})
    form = html.at_css(selector) or raise "no form matches #{selector}"
    values = form.css("input[name], textarea[name], select[name]").each_with_object({}) { |input, acc|
      next if %w[submit button].include?(input["type"])
      next if %w[checkbox radio].include?(input["type"]) && !input.key?("checked")

      value = case input.name
              when "textarea" then input.text
              when "select" then (input.at_css("option[selected]") || input.at_css("option"))&.[]("value")
              else input["value"]
              end
      if input["name"].end_with?("[]")
        (acc[input["name"]] ||= []) << value
      else
        acc[input["name"]] = value
      end
    }
    method = (form.at_css("input[name=_method]")&.[]("value") || form["method"] || "get").downcase
    values.delete("_method")
    send(method == "get" ? :get : :post, "#{BASE}#{form["action"]}", values.merge(fields).compact)
  end
end
