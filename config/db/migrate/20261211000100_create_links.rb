# frozen_string_literal: true

# Ordered links shown in the sidebar or the footer. A link points either
# to a static page (labelled with the page's title) or to an external URL
# (labelled per language).
ROM::SQL.migration do
  change do
    create_table :links do
      primary_key :id
      column :area, String, null: false
      column :position, Integer, null: false
      foreign_key :page_id, :pages, on_delete: :cascade
      column :url, String

      index [:area, :position]
    end

    create_table :link_labels do
      foreign_key :link_id, :links, null: false, on_delete: :cascade
      foreign_key :language_code, :languages, type: String, key: :code, null: false
      column :label, String, null: false

      primary_key [:link_id, :language_code]
    end
  end
end
