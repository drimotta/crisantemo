# frozen_string_literal: true

# Slugs of merged tags, redirecting (301) to the tag they were merged into.
ROM::SQL.migration do
  change do
    create_table :tag_redirects do
      column :slug, String, primary_key: true
      foreign_key :tag_id, :tags, null: false, on_delete: :cascade
    end
  end
end
