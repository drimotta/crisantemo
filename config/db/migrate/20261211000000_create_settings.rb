# frozen_string_literal: true

# Site-wide settings edited in the admin panel, one row per key, with the
# value stored as JSON. See Repos::SettingsRepo for keys and defaults.
ROM::SQL.migration do
  change do
    create_table :settings do
      column :key, String, primary_key: true
      column :value, String, text: true, null: false
    end
  end
end
