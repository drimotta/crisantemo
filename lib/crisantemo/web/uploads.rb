# frozen_string_literal: true

require "rack/files"

module Crisantemo
  module Web
    # Serves stored post images at /uploads/store/<id>, from the "store"
    # folder under the uploads_dir setting.
    #
    # The app serves them itself, so they work under a mount path with no
    # extra web server rule. Only "store" is reachable: files waiting in
    # the "cache" from unsaved forms are never public. Rack::Files refuses
    # paths that climb out of the folder. Ids are random and files never
    # change, so browsers may cache them for a year.
    class Uploads
      PREFIX = "/uploads/store/"
      CACHE_CONTROL = "public, max-age=31536000, immutable"

      # @param dir [#call] returns the absolute uploads folder; called per
      #   request because the folder is known only once the app boots
      def initialize(app, dir: -> { Hanami.app["uploads.dir"] })
        @app = app
        @dir = dir
      end

      def call(env)
        path = env["PATH_INFO"].to_s
        return @app.call(env) unless path.start_with?(PREFIX) && %w[GET HEAD].include?(env["REQUEST_METHOD"])

        files = Rack::Files.new(File.join(@dir.call, "store"), {"cache-control" => CACHE_CONTROL})
        files.call(env.merge("PATH_INFO" => path.delete_prefix(PREFIX.chomp("/"))))
      end
    end
  end
end
