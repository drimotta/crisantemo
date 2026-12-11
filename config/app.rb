# frozen_string_literal: true

require "hanami"
require "sequel"
require_relative "../lib/crisantemo/web/language_suffix"
require_relative "../lib/crisantemo/web/error_pages"
require_relative "../lib/crisantemo/web/security_headers"
require_relative "../lib/crisantemo/web/uploads"

# Store and read every timestamp in UTC. Scheduling compares publication
# dates with the current time, so a local-time default would shift posts
# by the server's offset. Display time zones are applied in views.
Sequel.default_timezone = :utc

module Crisantemo
  class App < Hanami::App
    # Interface strings ship for these locales. A language enabled in the
    # admin panel without its own file falls back to English strings.
    config.i18n.available_locales = %i[en pt-br de]
    config.i18n.fallbacks = true

    # Outermost: hardening headers and the CSP on every response,
    # including error pages.
    config.middleware.use Crisantemo::Web::SecurityHeaders

    # Turns 404/500 responses and exceptions (including the language
    # middleware's 404) into the site's error pages.
    config.middleware.use Crisantemo::Web::ErrorPages

    # Stored post images (/uploads/store/...), before language handling:
    # their paths carry no language suffix.
    config.middleware.use Crisantemo::Web::Uploads

    # Must run before routing: it rewrites PATH_INFO to drop the language
    # suffix (see Crisantemo::Web::LanguageSuffix).
    config.middleware.use Crisantemo::Web::LanguageSuffix
  end
end
