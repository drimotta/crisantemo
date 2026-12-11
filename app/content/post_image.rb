# frozen_string_literal: true

require "json"

module Crisantemo
  module Content
    # A post's accompanying image: builds Shrine attachers for the editor
    # and admin actions, and turns the stored JSON (posts.image_data) into
    # what pages need to show it.
    #
    # Stored files are served at /uploads/store/<id> (see
    # Crisantemo::Web::Uploads); views prefix the mount path.
    class PostImage
      # Not used directly: depending on it starts the uploads provider,
      # which sets up the Shrine storages attachers need.
      include Deps["uploads.dir"]

      # A stored image as pages show it. `path` is relative to the app's
      # mount path; `filename` is the name it was uploaded with.
      Image = Data.define(:path, :width, :height, :filename)

      # @param data [String, nil] posts.image_data, or nil for no image
      # @return [PostImageUploader::Attacher]
      def attacher(data = nil)
        PostImageUploader::Attacher.from_data(data && JSON.parse(data))
      end

      # @param data [String, nil] posts.image_data
      # @return [Image, nil] nil when there is no stored image
      def image(data)
        file = attacher(data).file
        return unless file&.storage_key == :store

        Image.new(path: "/uploads/store/#{file.id}", width: file.width, height: file.height,
                  filename: file.original_filename)
      end

      # The attacher for a submitted form: the post's image, replaced by a
      # newly chosen file or by the one kept from a failed save, or
      # emptied when the admin asked to remove it. A chosen file wins over
      # removal: it is the newer intent.
      #
      # @param data [String, nil] the post's current posts.image_data
      # @param upload [Hash, nil] the file field, as Rack parses it
      # @param cached [String, nil] the hidden image_cache field
      # @param remove [Boolean] the "Remove the image" checkbox
      # @return [PostImageUploader::Attacher]
      def from_form(data, upload:, cached:, remove: false)
        attacher = attacher(data)
        if upload.is_a?(Hash) && upload[:tempfile]
          attacher.assign(upload)
        elsif !cached.to_s.empty?
          assign_cached(attacher, cached)
        elsif remove
          attacher.attach(nil)
        end
        attacher
      end

      # Form fields that keep a chosen file across a failed save.
      #
      # @param attacher [PostImageUploader::Attacher]
      # @return [Hash] :image_cache (cached JSON) and :image_filename, or {}
      def form_state(attacher)
        return {} unless attacher.changed? && attacher.cached?

        {image_cache: attacher.cached_data, image_filename: attacher.file.original_filename}
      end

      private

      # Shrine accepts only files from the "cache" storage here, so a
      # forged field can't attach someone else's stored file. A malformed
      # one is ignored.
      def assign_cached(attacher, cached)
        attacher.assign(cached)
      rescue JSON::ParserError, Shrine::Error
        nil
      end
    end
  end
end
