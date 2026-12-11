# frozen_string_literal: true

# The default language, chosen in the admin panel: it takes the URLs
# without a language suffix, new content starts in it, and missing
# translations fall back to it. Exactly one language is the default;
# English was, so it stays the default here.
ROM::SQL.migration do
  up do
    add_column :languages, :default, TrueClass, null: false, default: false
    self[:languages].where(code: "en").update(default: true)
  end

  down do
    drop_column :languages, :default
  end
end
