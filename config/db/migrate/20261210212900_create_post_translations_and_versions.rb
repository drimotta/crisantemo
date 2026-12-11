# frozen_string_literal: true

# A post's content in one language, and the history of that content.
#
# Every save adds a version. `published_version_id` points to the version
# readers see; a translation without one is a draft.
ROM::SQL.migration do
  change do
    create_table :post_translations do
      primary_key :id
      foreign_key :post_id, :posts, null: false, on_delete: :cascade
      foreign_key :language_code, :languages, type: String, key: :code, null: false

      unique [:post_id, :language_code]
    end

    create_table :post_versions do
      primary_key :id
      foreign_key :post_translation_id, :post_translations, null: false, on_delete: :cascade
      column :title, String, null: false
      column :abstract, String, text: true
      column :lead, String, text: true
      column :body, String, text: true, null: false, default: ""
      # A minor edit (a typo fix) doesn't change the "edited on" note.
      column :minor, TrueClass, null: false, default: false
      column :created_at, DateTime, null: false
      # Set when this version goes public; nil while it is only a draft.
      column :published_at, DateTime
    end

    # Added after post_versions exists, since the two tables point at each other.
    alter_table :post_translations do
      add_foreign_key :published_version_id, :post_versions, on_delete: :set_null
    end
  end
end
