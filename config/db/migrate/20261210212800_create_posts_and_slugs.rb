# frozen_string_literal: true

# Posts and the shared slug namespace.
#
# Slugs live in their own table so that one unique index covers posts,
# static pages (added later) and old slugs kept for 301 redirects.
ROM::SQL.migration do
  change do
    create_table :posts do
      primary_key :id
      # A future date means the post is scheduled. Stored in UTC.
      column :published_at, DateTime, null: false
      column :deleted_at, DateTime
      column :created_at, DateTime, null: false
      column :updated_at, DateTime, null: false

      index :published_at
    end

    create_table :slugs do
      primary_key :id
      column :slug, String, null: false, unique: true
      foreign_key :post_id, :posts, on_delete: :cascade
      # Only one slug per owner is current; the others redirect to it.
      column :current, TrueClass, null: false, default: true

      index [:post_id, :current]
    end
  end
end
