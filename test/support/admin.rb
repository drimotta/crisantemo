# frozen_string_literal: true

require_relative "db"

# Base class for admin request tests. Requests go over https so the Secure
# session cookie round-trips in Rack::Test's cookie jar.
class AdminRequestTest < RequestTest
  BASE = "https://example.org"
  PASSWORD = "a long passphrase"

  def setup
    super
    Hanami.app["rate_limiter"].clear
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
