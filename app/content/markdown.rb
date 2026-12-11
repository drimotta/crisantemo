# frozen_string_literal: true

require "commonmarker"
require "rouge"
require "sanitize"
require "uri"

module Crisantemo
  module Content
    # Renders a post or page body from GitHub Flavored Markdown to safe HTML.
    #
    # This is the single place where user-authored Markdown becomes HTML, so
    # every public page that shows a body must go through it.
    #
    # Pipeline:
    # 1. commonmarker renders GFM in safe mode: raw HTML is omitted and
    #    dangerous link schemes (such as `javascript:`) are emptied.
    # 2. Fenced code blocks are highlighted on the server with Rouge.
    # 3. Images are restricted to `https://`, loaded lazily without a
    #    referrer, and a lone image with a title becomes a captioned figure.
    # 4. The result is sanitized against an allowlist (defense in depth).
    #
    # @example
    #   Crisantemo::Content::Markdown.new.call("Hello *world*")
    #   # => "<p>Hello <em>world</em></p>\n"
    class Markdown
      # commonmarker options. `unsafe: false` keeps raw HTML out of the output.
      COMMONMARKER_OPTIONS = {
        render: {unsafe: false},
        extension: {
          strikethrough: true,
          table: true,
          autolink: true,
          tasklist: false,
          footnotes: true
        }
      }.freeze

      # Allowlist applied after rendering. It mirrors exactly what steps 1-3
      # can emit; anything else is dropped.
      SANITIZE_CONFIG = Sanitize::Config.freeze_config(
        elements: %w[
          a blockquote br code del em figcaption figure h1 h2 h3 h4 h5 h6 hr
          img li ol p pre section span strong sup table tbody td th thead tr ul
        ],
        attributes: {
          "a" => %w[href id class aria-label],
          "img" => %w[src alt loading referrerpolicy],
          "li" => %w[id],
          "pre" => %w[class],
          "code" => %w[class],
          "span" => %w[class],
          "sup" => %w[class],
          "section" => %w[class],
          "th" => %w[align],
          "td" => %w[align]
        },
        protocols: {
          "a" => {"href" => ["http", "https", "mailto", :relative]},
          "img" => {"src" => ["https"]}
        }
      )

      # @param source [String] Markdown text written by an admin
      # @return [String] sanitized HTML, safe to emit without further escaping
      def call(source)
        html = Commonmarker.to_html(
          utf8(source),
          options: COMMONMARKER_OPTIONS,
          # Highlighting is done with Rouge below, so commonmarker's built-in
          # highlighter is disabled and leaves `<pre lang="...">` blocks.
          plugins: {syntax_highlighter: nil}
        )

        fragment = Nokogiri::HTML5.fragment(html)
        highlight_code_blocks(fragment)
        process_images(fragment)

        Sanitize.fragment(fragment.to_html, SANITIZE_CONFIG)
      end

      private

      # commonmarker refuses non-UTF-8 strings; database and request strings
      # may arrive tagged as binary or ASCII even when the bytes are UTF-8.
      def utf8(source)
        source.to_s.dup.force_encoding(Encoding::UTF_8).scrub
      end

      # Replaces `<pre lang="x"><code>` with Rouge output when the language is
      # known. Unknown languages keep commonmarker's escaped plain text.
      def highlight_code_blocks(fragment)
        fragment.css("pre[lang]").each do |pre|
          language = pre["lang"]
          pre.remove_attribute("lang")
          lexer = Rouge::Lexer.find(language)
          next unless lexer

          tokens = lexer.lex(pre.text)
          pre["class"] = "highlight language-#{lexer.tag}"
          # Rouge escapes every token, so its output is safe to parse as HTML.
          pre.inner_html = "<code>#{Rouge::Formatters::HTML.new.format(tokens)}</code>"
        end
      end

      # Applies the image rules from docs/DESCRIPTION.md (Content format).
      def process_images(fragment)
        fragment.css("img").each do |img|
          next img.remove unless https?(img["src"])

          img["loading"] = "lazy"
          img["referrerpolicy"] = "no-referrer"
          caption = img.remove_attribute("title")&.value

          paragraph = img.parent
          wrap_in_figure(img, paragraph, caption) if lone_image?(img, paragraph)
        end

        # Paragraphs left empty by removed images would render as blank space.
        fragment.css("p").each { |p| p.remove if p.children.all? { blank_node?(_1) } }
      end

      def https?(url)
        URI.parse(url.to_s).scheme == "https"
      rescue URI::InvalidURIError
        false
      end

      def lone_image?(img, paragraph)
        paragraph&.name == "p" &&
          paragraph.children.reject { blank_node?(_1) } == [img]
      end

      def blank_node?(node)
        node.text? && node.text.strip.empty?
      end

      def wrap_in_figure(img, paragraph, caption)
        figure = Nokogiri::XML::Node.new("figure", paragraph.document)
        figure.add_child(img)
        if caption && !caption.strip.empty?
          figcaption = Nokogiri::XML::Node.new("figcaption", paragraph.document)
          figcaption.content = caption
          figure.add_child(figcaption)
        end
        paragraph.replace(figure)
      end
    end
  end
end
