# frozen_string_literal: true

require "hanami/boot"

# CRISANTEMO_MOUNT_PATH serves the app under a path (for example "/blog")
# behind a reverse proxy, which can't pass SCRIPT_NAME to Puma. Rack's
# URLMap sets SCRIPT_NAME, so every link, redirect and asset URL follows.
mount_path = ENV.fetch("CRISANTEMO_MOUNT_PATH", "").strip.chomp("/")

if mount_path.empty?
  run Hanami.app
else
  map(mount_path) { run Hanami.app }
end
