# frozen_string_literal: true

module Crisantemo
  module Actions
    module Feeds
      # /robots.txt: allows the public site, disallows the admin, and
      # points to the sitemap. Paths include the mount path.
      #
      # Crawlers only read /robots.txt at the domain root: when the app is
      # mounted under a path, the HTTP server must serve this response there.
      class Robots < Crisantemo::Action
        def handle(request, response)
          mount = request.env["SCRIPT_NAME"].to_s

          response.headers["Content-Type"] = "text/plain; charset=utf-8"
          response.body = <<~TXT
            User-agent: *
            Disallow: #{mount}/admin

            Sitemap: #{request.base_url}#{mount}/sitemap.xml
          TXT
        end
      end
    end
  end
end
