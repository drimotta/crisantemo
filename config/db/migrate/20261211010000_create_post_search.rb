# frozen_string_literal: true

# Full-text index of the published version of each post translation.
#
# Triggers keep it in step with publishing, whatever code changes
# `published_version_id`, so search can never show drafts or stale text.
# `remove_diacritics 2` lets "crisantemo" match "crisântemo".
ROM::SQL.migration do
  up do
    run <<~SQL
      CREATE VIRTUAL TABLE post_search USING fts5(
        title, abstract, lead, body,
        post_translation_id UNINDEXED,
        tokenize = 'unicode61 remove_diacritics 2'
      )
    SQL

    index_published = <<~SQL
      INSERT INTO post_search (post_translation_id, title, abstract, lead, body)
      SELECT NEW.id, v.title, coalesce(v.abstract, ''), coalesce(v.lead, ''), v.body
      FROM post_versions v WHERE v.id = NEW.published_version_id;
    SQL

    run <<~SQL
      CREATE TRIGGER post_search_after_insert AFTER INSERT ON post_translations
      WHEN NEW.published_version_id IS NOT NULL
      BEGIN
        #{index_published}
      END
    SQL

    run <<~SQL
      CREATE TRIGGER post_search_after_update AFTER UPDATE OF published_version_id ON post_translations
      BEGIN
        DELETE FROM post_search WHERE post_translation_id = OLD.id;
        #{index_published}
      END
    SQL

    run <<~SQL
      CREATE TRIGGER post_search_after_delete AFTER DELETE ON post_translations
      BEGIN
        DELETE FROM post_search WHERE post_translation_id = OLD.id;
      END
    SQL

    # Index what is already published.
    run <<~SQL
      INSERT INTO post_search (post_translation_id, title, abstract, lead, body)
      SELECT t.id, v.title, coalesce(v.abstract, ''), coalesce(v.lead, ''), v.body
      FROM post_translations t JOIN post_versions v ON v.id = t.published_version_id
    SQL
  end

  down do
    run "DROP TRIGGER IF EXISTS post_search_after_insert"
    run "DROP TRIGGER IF EXISTS post_search_after_update"
    run "DROP TRIGGER IF EXISTS post_search_after_delete"
    run "DROP TABLE IF EXISTS post_search"
  end
end
