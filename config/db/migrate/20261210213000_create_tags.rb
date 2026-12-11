# frozen_string_literal: true

# Tags have one slug shared by every language, and a name per language.
ROM::SQL.migration do
  change do
    create_table :tags do
      primary_key :id
      column :slug, String, null: false, unique: true
    end

    create_table :tag_names do
      foreign_key :tag_id, :tags, null: false, on_delete: :cascade
      foreign_key :language_code, :languages, type: String, key: :code, null: false
      column :name, String, null: false

      primary_key [:tag_id, :language_code]
    end

    create_table :post_tags do
      foreign_key :post_id, :posts, null: false, on_delete: :cascade
      foreign_key :tag_id, :tags, null: false, on_delete: :cascade

      primary_key [:post_id, :tag_id]
    end
  end
end
