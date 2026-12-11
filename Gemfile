# frozen_string_literal: true

source "https://rubygems.org"

gem "hanami", "~> 3.0.0"
gem "hanami-assets", "~> 3.0.0"
gem "hanami-action", "~> 3.0.0"
gem "hanami-db", "~> 3.0.0"
gem "hanami-mailer", "~> 3.0.0"
gem "hanami-router", "~> 3.0.0"
gem "hanami-view", "~> 3.0.0"

gem "dry-types", "~> 1.7"
gem "dry-operation", ">= 1.0.1"
gem "dry-validation", "~> 1.11"
gem "i18n", "~> 1.14"
gem "puma", ">= 7.1"
gem "rake"
gem "sqlite3"

# Content rendering: GitHub Flavored Markdown, server-side code highlighting,
# and allowlist HTML sanitization as defense in depth.
gem "commonmarker", "~> 2.0"
gem "rouge", "~> 4.0"
gem "sanitize", "~> 7.0"

# Post image uploads: Shrine stores them on disk; Marcel tells the real
# file type from its content, FastImage reads the width and height.
gem "shrine", "~> 3.6"
gem "marcel", "~> 1.0"
gem "fastimage", "~> 2.4"

# Admin passwords are hashed with argon2id.
gem "argon2", "~> 2.3"

# Site time zone: dates are stored in UTC and shown in the configured zone.
gem "tzinfo", "~> 2.0"
gem "tzinfo-data"

group :development do
  gem "hanami-webconsole", "~> 3.0.0"
end

group :development, :test do
  gem "dotenv"

  # Fails CI on gems with known vulnerabilities.
  gem "bundler-audit", require: false
end

group :cli, :development do
  gem "hanami-reloader", "~> 3.0.0"
end

group :cli, :development, :test do
  gem "hanami-minitest", "~> 3.0.0"
end

group :test do
  # Database
  gem "database_cleaner-sequel"

  # Web integration
  gem "capybara"
  gem "rack-test"

  # Browser tests in headless Chrome. WCAG checks inject axe-core from npm.
  gem "cuprite"
end
