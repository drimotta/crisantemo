# frozen_string_literal: true

# Every post has an accompanying image (uploaded with Shrine), and every
# version of a translation describes it in its own language.
#
# Both columns allow NULL so posts saved before images were required stay
# valid; the editor requires an image and alt text on every new save.
ROM::SQL.migration do
  change do
    # Shrine's JSON for the stored file: id, storage and metadata.
    add_column :posts, :image_data, String, text: true
    add_column :post_versions, :image_alt, String
  end
end
