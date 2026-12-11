# frozen_string_literal: true

require "rack/test"
require "zlib"

# Image files for upload tests, built in code so no binary fixtures are
# checked in. Included in every test (see the bottom of this file).
module UploadHelpers
  FILES_DIR = Pathname(Dir.mktmpdir("crisantemo-upload-files"))

  # A valid PNG of the given size, solid red.
  #
  # @return [Pathname]
  def self.png(width: 4, height: 3)
    path = FILES_DIR.join("flower-#{width}x#{height}.png")
    return path if path.exist?

    chunk = ->(type, data) { [data.bytesize].pack("N") + type + data + [Zlib.crc32(type + data)].pack("N") }
    rows = Array.new(height) { "\x00".b + ("\xFF\x00\x00".b * width) }.join
    path.binwrite("\x89PNG\r\n\x1A\n".b +
                  chunk.call("IHDR", [width, height, 8, 2, 0, 0, 0].pack("NNCCCCC")) +
                  chunk.call("IDAT", Zlib::Deflate.deflate(rows)) +
                  chunk.call("IEND", ""))
    path
  end

  # A text file pretending to be a PNG.
  #
  # @return [Pathname]
  def self.fake_png
    path = FILES_DIR.join("not-an-image.png")
    path.write("just text") unless path.exist?
    path
  end

  # @return [Rack::Test::UploadedFile] a PNG, as a browser would send it
  def uploaded_png(**size) = Rack::Test::UploadedFile.new(UploadHelpers.png(**size).to_s, "image/png")

  # @return [Rack::Test::UploadedFile] text sent as image/png
  def uploaded_fake_png = Rack::Test::UploadedFile.new(UploadHelpers.fake_png.to_s, "image/png")

  # Stores a PNG as a saved post image would be.
  #
  # @return [String] the JSON for posts.image_data
  def stored_image_data(**size)
    attacher = Hanami.app["content.post_image"].attacher
    attacher.assign(File.open(UploadHelpers.png(**size), "rb"))
    attacher.finalize
    attacher.column_data
  end
end

class Hanami::Minitest::Test
  include UploadHelpers
end
