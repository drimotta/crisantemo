# frozen_string_literal: true

require "pathname"
TEST_ROOT = Pathname(__dir__).realpath.freeze

ENV["HANAMI_ENV"] ||= "test"

# Uploads go to a throwaway folder, read by the settings at boot.
require "tmpdir"
ENV["UPLOADS_DIR"] ||= Dir.mktmpdir("crisantemo-uploads")
require "hanami/minitest"
require "hanami/prepare"

require_relative "support/minitest"
TEST_ROOT.glob("support/**/*.rb").sort.each { |f| require f }
