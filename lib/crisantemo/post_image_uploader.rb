# frozen_string_literal: true

require "shrine"

module Crisantemo
  # Shrine uploader for a post's accompanying image.
  #
  # Files go first to the "cache" storage (when a form is submitted, so a
  # failed save keeps them) and are promoted to "store" when the post is
  # saved. The storages are set up by the uploads provider
  # (config/providers/uploads.rb).
  #
  # Only raster formats browsers show natively are accepted. The type comes
  # from the file's content (Marcel), not its name or the browser's claim,
  # and SVG is excluded: it can carry scripts.
  class PostImageUploader < Shrine
    # MIME type => file extensions accepted for it.
    TYPES = {
      "image/jpeg" => %w[jpg jpeg],
      "image/png" => %w[png],
      "image/webp" => %w[webp],
      "image/avif" => %w[avif],
      "image/gif" => %w[gif]
    }.freeze

    MAX_SIZE = 10 * 1024 * 1024

    # Listed in error messages, matching TYPES.
    FORMAT_NAMES = "JPEG, PNG, WebP, AVIF or GIF"

    plugin :column # JSON for posts.image_data
    plugin :rack_file
    plugin :determine_mime_type, analyzer: :marcel
    plugin :store_dimensions, analyzer: :fastimage
    plugin :validation_helpers, default_messages: {
      max_size: ->(_max) { "must be at most #{MAX_SIZE / 1024 / 1024} MB" },
      mime_type_inclusion: ->(_list) { "must be a #{FORMAT_NAMES} image" },
      extension_inclusion: ->(_list) { "must have a #{TYPES.values.flatten.join(", ")} extension" }
    }
    plugin :cached_attachment_data
    plugin :remove_invalid

    Attacher.validate do
      validate_max_size MAX_SIZE
      # Stop at the type: the extension message would only add noise.
      if validate_mime_type(TYPES.keys)
        validate_extension TYPES.fetch(file.mime_type)
      end
    end
  end
end
