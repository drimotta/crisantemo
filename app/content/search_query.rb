# auto_register: false
# frozen_string_literal: true

module Crisantemo
  module Content
    # A reader's search text, made safe for SQLite FTS5.
    #
    # FTS5 has its own query language (AND/OR/NOT/NEAR, `*`, `^`, column
    # filters, parentheses). Passing user text through unchanged lets
    # readers trigger syntax errors (500s) or unexpected queries. Instead,
    # each whitespace-separated word becomes a quoted string, so the text is
    # searched literally and every word must match.
    #
    # @example
    #   SearchQuery.new('ruby NEAR(x').to_fts # => '"ruby" "NEAR(x"'
    class SearchQuery
      # Longest text accepted; the rest is ignored.
      MAX_LENGTH = 200

      # @return [String] the trimmed, truncated text, for redisplay
      attr_reader :text

      # @param input [String, nil] the raw `q` parameter
      def initialize(input)
        @text = input.to_s.dup.force_encoding(Encoding::UTF_8).scrub("")[0, MAX_LENGTH].strip
      end

      # @return [Boolean] true when there is nothing to search for
      def blank? = text.empty?

      # @return [String] an FTS5 MATCH expression
      def to_fts
        text.split(/\s+/).map { |word| %("#{word.gsub('"', '""')}") }.join(" ")
      end
    end
  end
end
