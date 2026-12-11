# frozen_string_literal: true

require "commonmarker"
require "uri"

module Crisantemo
  module Content
    # Checks the images of a Markdown body before it is saved.
    #
    # Images must be `https://`, come from a host in the image allowlist
    # (Settings), and have alt text. The renderer and the CSP enforce the
    # first two again when the page is shown; this check gives the author a
    # clear error instead of a silently missing image.
    class ImageCheck
      # @param body [String] Markdown
      # @param allowed_hosts [Array<String>]
      # @return [Array<String>] one message per problem; empty when fine
      def call(body, allowed_hosts:)
        document = Commonmarker.parse(body.to_s.dup.force_encoding(Encoding::UTF_8).scrub,
                                      options: Markdown::COMMONMARKER_OPTIONS)
        problems = []
        document.walk do |node|
          next unless node.type == :image

          problems.concat(check_image(node.url.to_s, alt_text(node), allowed_hosts))
        end
        problems
      end

      private

      def check_image(url, alt, allowed_hosts)
        problems = []
        uri = begin
          URI.parse(url)
        rescue URI::InvalidURIError
          nil
        end

        if uri&.scheme != "https" || uri.host.nil?
          problems << "Image #{url}: must use an https:// URL"
        elsif !allowed_hosts.include?(uri.host)
          problems << "Image #{url}: #{uri.host} is not an allowed image host"
        end
        problems << "Image #{url}: needs alt text" if alt.strip.empty?
        problems
      end

      def alt_text(node)
        text = +""
        node.walk { text << _1.string_content if _1.type == :text }
        text
      end
    end
  end
end
