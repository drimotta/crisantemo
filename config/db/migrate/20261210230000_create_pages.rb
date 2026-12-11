# frozen_string_literal: true

# Static pages: undated, translated, not versioned. Saving publishes.
# Their slugs share the `slugs` table with posts, so one unique index
# keeps the two from colliding.
ROM::SQL.migration do
  change do
    create_table :pages do
      primary_key :id
      column :deleted_at, DateTime
      column :created_at, DateTime, null: false
      column :updated_at, DateTime, null: false
    end

    create_table :page_translations do
      primary_key :id
      foreign_key :page_id, :pages, null: false, on_delete: :cascade
      foreign_key :language_code, :languages, type: String, key: :code, null: false
      column :title, String, null: false
      column :lead, String, text: true
      column :body, String, text: true, null: false, default: ""
      column :updated_at, DateTime, null: false

      unique [:page_id, :language_code]
    end

    alter_table :slugs do
      # Exactly one of post_id and page_id is set; enforced by the repos,
      # since SQLite can't add a CHECK constraint to an existing table.
      add_foreign_key :page_id, :pages, on_delete: :cascade
      add_index [:page_id, :current]
    end
  end
end
