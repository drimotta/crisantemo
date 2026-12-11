# frozen_string_literal: true

require "nokogiri"

module Crisantemo
  module Feeds
    # Builds the Atom feed of one language (RFC 4287).
    #
    # Nokogiri's builder escapes every text node, so titles and summaries
    # written by admins can't inject markup into feed readers.
    class Atom
      include Deps["content.excerpt"]

      NAMESPACE = "http://www.w3.org/2005/Atom"

      # @param entries [Array<Repos::PostRepo::Entry>] newest first
      # @param language [String] the feed's language code
      # @param title [String] the site title in that language
      # @param author [String] shown as the feed author
      # @param self_url [String] absolute URL of this feed
      # @param home_url [String] absolute URL of the index in that language
      # @param post_url [#call] slug => absolute URL of the post
      # @return [String] the XML document
      def call(entries:, language:, title:, author:, self_url:, home_url:, post_url:)
        updated = entries.map(&:published_at).max || Time.at(0).utc

        Nokogiri::XML::Builder.new(encoding: "UTF-8") { |xml|
          xml.feed(xmlns: NAMESPACE, "xml:lang" => language) do
            xml.id_ self_url
            xml.title title
            xml.updated timestamp(updated)
            xml.author { xml.name author }
            xml.link(rel: "self", type: "application/atom+xml", href: self_url)
            xml.link(rel: "alternate", type: "text/html", href: home_url)

            entries.each do |entry|
              url = post_url.call(entry.slug)
              xml.entry do
                xml.id_ url
                xml.title entry.title
                xml.link(rel: "alternate", type: "text/html", href: url)
                xml.published timestamp(entry.published_at)
                xml.updated timestamp(entry.published_at)
                xml.summary excerpt.call(abstract: entry.abstract, body: entry.body)
              end
            end
          end
        }.to_xml
      end

      private

      def timestamp(time) = time.utc.strftime("%Y-%m-%dT%H:%M:%SZ")
    end
  end
end
