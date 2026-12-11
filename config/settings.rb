# frozen_string_literal: true

module Crisantemo
  class Settings < Hanami::Settings
    # Folder for uploaded post images (UPLOADS_DIR), relative to the app
    # root unless absolute. In production it must sit outside the release
    # folders, so uploads survive deploys (deploy/setup.sh sets it).
    setting :uploads_dir, default: "public/uploads", constructor: Types::String
  end
end
