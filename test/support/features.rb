# frozen_string_literal: true

require "capybara/cuprite"
require "json"
require_relative "db"

# Headless Chrome through the Chrome DevTools Protocol (no Selenium).
Capybara.register_driver(:cuprite) do |app|
  Capybara::Cuprite::Driver.new(app, window_size: [1280, 900], headless: true, process_timeout: 20)
end
Capybara.default_driver = :cuprite
Capybara.javascript_driver = :cuprite
Capybara.server = :puma, {Silent: true}
Capybara.default_max_wait_time = 3

# Base class for browser tests. The app runs in another thread, so each
# test truncates tables instead of rolling back a transaction.
class FeatureTest < Hanami::Minitest::FeatureTest
  include TestSupport::DB
  js!

  # WCAG levels checked by axe-core. docs/DESCRIPTION.md requires 2.2 AA.
  WCAG_TAGS = %w[wcag2a wcag2aa wcag21a wcag21aa wcag22aa].freeze

  # axe-core, from the npm devDependency (see package.json).
  AXE_SOURCE = File.read(File.expand_path("../../node_modules/axe-core/axe.min.js", __dir__))

  # Runs axe-core on the current page and fails with a readable report
  # when it finds any WCAG A or AA violation.
  def assert_accessible
    page.execute_script(AXE_SOURCE) unless page.evaluate_script("typeof window.axe !== 'undefined'")
    violations = page.evaluate_async_script(<<~JS, WCAG_TAGS)
      const [tags, done] = arguments;
      axe.run(document, {runOnly: {type: "tag", values: tags}}).then((result) =>
        done(result.violations.map((v) => ({
          id: v.id, impact: v.impact, help: v.help,
          nodes: v.nodes.map((n) => n.target.join(" ")).slice(0, 5)
        })))
      );
    JS

    report = violations.map { "#{_1["impact"]} #{_1["id"]}: #{_1["help"]} at #{_1["nodes"].join(", ")}" }
    assert_empty violations, "Accessibility violations on #{page.current_path}:\n#{report.join("\n")}"
  end

  # Password of the admin that #sign_in_as_admin creates.
  ADMIN_PASSWORD = "a long passphrase"

  # Creates an admin (Ada) and signs in through the sign-in form.
  #
  # @return [void]
  def sign_in_as_admin
    Hanami.app["auth.users"].create(display_name: "Ada", email: "ada@example.com", password: ADMIN_PASSWORD)
    visit "/admin/sign-in"
    fill_in "Email", with: "ada@example.com"
    fill_in "Password", with: ADMIN_PASSWORD
    click_button "Sign in"
    assert_text "Dashboard"
  end

  # Resizes the browser viewport.
  def resize_to(width, height = 900)
    page.current_window.resize_to(width, height)
  end
end
