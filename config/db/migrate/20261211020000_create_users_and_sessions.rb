# frozen_string_literal: true

# Admin users and their server-side sessions.
#
# The session cookie holds a random token; only its SHA-256 digest is
# stored, so a leaked database can't be used to hijack sessions. Each
# session has its own CSRF token for admin forms.
ROM::SQL.migration do
  change do
    create_table :users do
      primary_key :id
      column :display_name, String, null: false
      # Stored lowercased; unique.
      column :email, String, null: false, unique: true
      column :password_hash, String, null: false
      column :created_at, DateTime, null: false
      column :updated_at, DateTime, null: false
    end

    create_table :sessions do
      primary_key :id
      foreign_key :user_id, :users, null: false, on_delete: :cascade
      column :token_digest, String, null: false, unique: true
      column :csrf_token, String, null: false
      column :created_at, DateTime, null: false
      column :last_seen_at, DateTime, null: false

      index :user_id
    end

    alter_table :post_versions do
      # Who saved the version; kept when the user is deleted.
      add_foreign_key :user_id, :users, on_delete: :set_null
    end
  end
end
