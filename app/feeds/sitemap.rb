# frozen_string_literal: true

require "nokogiri"

module Crisantemo
  module Feeds
    # Builds sitemap.xml: the index in every enabled language, then every
    # public post and page in each language it exists in, with hreflang
    # alternates (xhtml:link) between translations.
    class Sitemap
      NAMESPACE = "http://www.sitemaps.org/schemas/sitemap/0.9"
      XHTML = "http://www.w3.org/1999/xhtml"

      # @param languages [Array<String>] enabled language codes
      # @param documents [Array<#slug, #languages>] public posts and pages
      # @param url [#call] (path, language) => absolute URL
      # @return [String] the XML document
      def call(languages:, documents:, url:)
        Nokogiri::XML::Builder.new(encoding: "UTF-8") { |xml|
          xml.urlset(xmlns: NAMESPACE, "xmlns:xhtml" => XHTML) do
            add(xml, "/", languages, url)
            documents.each do |document|
              add(xml, "/#{document.slug}", document.languages & languages, url)
            end
          end
        }.to_xml
      end

      private

      def add(xml, path, languages, url)
        languages.each do |language|
          xml.url do
            xml.loc url.call(path, language)
            languages.each do |alternate|
              xml["xhtml"].link(rel: "alternate", hreflang: alternate, href: url.call(path, alternate))
            end
          end
        end
      end
    end
  end
end
