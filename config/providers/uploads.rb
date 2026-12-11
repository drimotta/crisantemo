# frozen_string_literal: true

# Shrine storages for uploaded post images, on disk under the uploads_dir
# setting: "cache" holds files from submitted forms until the post saves,
# "store" holds saved images (served at /uploads/store/, see
# Crisantemo::Web::Uploads). Registers "uploads.dir", the absolute folder.
Hanami.app.register_provider(:uploads) do
  prepare do
    require "shrine/storage/file_system"
    require "crisantemo/post_image_uploader"
  end

  start do
    dir = File.expand_path(target["settings"].uploads_dir, target.root)
    Crisantemo::PostImageUploader.storages = {
      cache: Shrine::Storage::FileSystem.new(File.join(dir, "cache")),
      store: Shrine::Storage::FileSystem.new(File.join(dir, "store"))
    }
    register "uploads.dir", dir
  end
end
