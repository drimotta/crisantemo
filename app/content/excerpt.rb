# frozen_string_literal: true

require "commonmarker"

module Crisantemo
  module Content
    # Builds the plain-text summary shown in listings (index, archives,
    # search results, feeds, meta description).
    #
    # The abstract wins when present. Otherwise it is the first top-level
    # prose paragraph of the Markdown body, with formatting removed.
    #
    # The result is plain text: views must still escape it when emitting HTML.
    #
    # @example
    #   Excerpt.new.call(abstract: nil, body: "# Hi\n\nFirst *para*.")
    #   # => "First para."
    class Excerpt
      # @param abstract [String, nil] the translation's optional abstract
      # @param body [String] the translation's Markdown body
      # @return [String] plain text, possibly empty
      def call(abstract:, body:)
        stripped = abstract.to_s.strip
        return stripped unless stripped.empty?

        first_prose_paragraph(body.to_s)
      end

      private

      # Only paragraphs directly under the document count as prose: those
      # inside quotes or lists are not how a post "starts".
      def first_prose_paragraph(body)
        document = Commonmarker.parse(body.dup.force_encoding(Encoding::UTF_8).scrub,
                                      options: Markdown::COMMONMARKER_OPTIONS)
        document.each do |node|
          next unless node.type == :paragraph

          text = plain_text(node).gsub(/\s+/, " ").strip
          return text unless text.empty?
        end
        ""
      end

      # Collects visible text, skipping images (their alt text is not prose),
      # footnote markers, and raw HTML tags.
      def plain_text(node)
        node.each.map { |child|
          case child.type
          when :text, :code then child.string_content
          when :softbreak, :linebreak then " "
          when :image, :footnote_reference, :html_inline then ""
          else plain_text(child)
          end
        }.join
      end
    end
  end
end
