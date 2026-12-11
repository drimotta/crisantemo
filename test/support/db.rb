# frozen_string_literal: true

require "nokogiri"
require_relative "db/cleaning"
require_relative "content_factory"

module TestSupport
  # Database support for tests: cleaning between tests and the content
  # factory.
  module DB
    def self.included(mod)
      mod.include DB::Cleaning
      mod.include ContentFactory
    end
  end
end

# Base class for tests that touch the database without HTTP.
class DBTest < Hanami::Minitest::Test
  include TestSupport::DB
end

# Base class for request tests (Rack::Test against the whole app). They
# all touch the database, since every page reads languages.
class RequestTest < Hanami::Minitest::RequestTest
  include TestSupport::DB

  # @return [Nokogiri::HTML5::Document] the last response body, parsed
  def html = Nokogiri::HTML5(last_response.body)
end
