# frozen_string_literal: true

# Languages the site can be read in. The code is also the URL suffix
# (for example `pt-br`). English is the default and can't be disabled.
ROM::SQL.migration do
  change do
    create_table :languages do
      column :code, String, primary_key: true
      column :name, String, null: false
      column :enabled, TrueClass, null: false, default: true
      column :position, Integer, null: false, default: 0
    end
  end
end
