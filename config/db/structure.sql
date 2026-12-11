CREATE TABLE `schema_migrations`(`filename` varchar(255) NOT NULL PRIMARY KEY);
CREATE TABLE `languages`(
  `code` varchar(255) NOT NULL PRIMARY KEY,
  `name` varchar(255) NOT NULL,
  `enabled` boolean DEFAULT(1) NOT NULL,
  `position` integer DEFAULT(0) NOT NULL
  ,
  `default` boolean DEFAULT(0) NOT NULL
);
CREATE TABLE `posts`(
  `id` integer NOT NULL PRIMARY KEY AUTOINCREMENT,
  `published_at` timestamp NOT NULL,
  `deleted_at` timestamp,
  `created_at` timestamp NOT NULL,
  `updated_at` timestamp NOT NULL
  ,
  `image_data` text
);
CREATE INDEX `posts_published_at_index` ON `posts`(`published_at`);
CREATE TABLE `slugs`(
  `id` integer NOT NULL PRIMARY KEY AUTOINCREMENT,
  `slug` varchar(255) NOT NULL UNIQUE,
  `post_id` integer REFERENCES `posts` ON DELETE CASCADE,
  `current` boolean DEFAULT(1) NOT NULL,
  `page_id` integer REFERENCES `pages` ON DELETE CASCADE
);
CREATE INDEX `slugs_post_id_current_index` ON `slugs`(`post_id`, `current`);
CREATE TABLE `post_translations`(
  `id` integer NOT NULL PRIMARY KEY AUTOINCREMENT,
  `post_id` integer NOT NULL REFERENCES `posts` ON DELETE CASCADE,
  `language_code` varchar(255) NOT NULL REFERENCES `languages`(`code`),
  `published_version_id` integer REFERENCES `post_versions` ON DELETE SET NULL,
  UNIQUE(`post_id`, `language_code`)
);
CREATE TABLE `post_versions`(
  `id` integer NOT NULL PRIMARY KEY AUTOINCREMENT,
  `post_translation_id` integer NOT NULL REFERENCES `post_translations` ON DELETE CASCADE,
  `title` varchar(255) NOT NULL,
  `abstract` text,
  `lead` text,
  `body` text DEFAULT('') NOT NULL,
  `minor` boolean DEFAULT(0) NOT NULL,
  `created_at` timestamp NOT NULL,
  `published_at` timestamp,
  `user_id` integer REFERENCES `users` ON DELETE SET NULL
  ,
  `image_alt` varchar(255)
);
CREATE TABLE `tags`(
  `id` integer NOT NULL PRIMARY KEY AUTOINCREMENT,
  `slug` varchar(255) NOT NULL UNIQUE
);
CREATE TABLE `tag_names`(
  `tag_id` integer NOT NULL REFERENCES `tags` ON DELETE CASCADE,
  `language_code` varchar(255) NOT NULL REFERENCES `languages`(`code`),
  `name` varchar(255) NOT NULL,
  PRIMARY KEY(`tag_id`, `language_code`)
);
CREATE TABLE `post_tags`(
  `post_id` integer NOT NULL REFERENCES `posts` ON DELETE CASCADE,
  `tag_id` integer NOT NULL REFERENCES `tags` ON DELETE CASCADE,
  PRIMARY KEY(`post_id`, `tag_id`)
);
CREATE TABLE `pages`(
  `id` integer NOT NULL PRIMARY KEY AUTOINCREMENT,
  `deleted_at` timestamp,
  `created_at` timestamp NOT NULL,
  `updated_at` timestamp NOT NULL
);
CREATE TABLE `page_translations`(
  `id` integer NOT NULL PRIMARY KEY AUTOINCREMENT,
  `page_id` integer NOT NULL REFERENCES `pages` ON DELETE CASCADE,
  `language_code` varchar(255) NOT NULL REFERENCES `languages`(`code`),
  `title` varchar(255) NOT NULL,
  `lead` text,
  `body` text DEFAULT('') NOT NULL,
  `updated_at` timestamp NOT NULL,
  UNIQUE(`page_id`, `language_code`)
);
CREATE INDEX `slugs_page_id_current_index` ON `slugs`(`page_id`, `current`);
CREATE TABLE `settings`(
  `key` varchar(255) NOT NULL PRIMARY KEY,
  `value` text NOT NULL
);
CREATE TABLE `links`(
  `id` integer NOT NULL PRIMARY KEY AUTOINCREMENT,
  `area` varchar(255) NOT NULL,
  `position` integer NOT NULL,
  `page_id` integer REFERENCES `pages` ON DELETE CASCADE,
  `url` varchar(255)
);
CREATE INDEX `links_area_position_index` ON `links`(`area`, `position`);
CREATE TABLE `link_labels`(
  `link_id` integer NOT NULL REFERENCES `links` ON DELETE CASCADE,
  `language_code` varchar(255) NOT NULL REFERENCES `languages`(`code`),
  `label` varchar(255) NOT NULL,
  PRIMARY KEY(`link_id`, `language_code`)
);
CREATE VIRTUAL TABLE post_search USING fts5(
  title,
  abstract,
  lead,
  body,
  post_translation_id UNINDEXED,
  tokenize = 'unicode61 remove_diacritics 2'
)
/* post_search(
  title,
  abstract,
  lead,
  body,
  post_translation_id
) */;
CREATE TABLE 'post_search_data'(id INTEGER PRIMARY KEY, block BLOB);
CREATE TABLE 'post_search_idx'(
  segid,
  term,
  pgno,
  PRIMARY KEY(segid, term)
) WITHOUT ROWID;
CREATE TABLE 'post_search_content'(id INTEGER PRIMARY KEY, c0, c1, c2, c3, c4);
CREATE TABLE 'post_search_docsize'(id INTEGER PRIMARY KEY, sz BLOB);
CREATE TABLE 'post_search_config'(k PRIMARY KEY, v) WITHOUT ROWID;
CREATE TRIGGER post_search_after_insert AFTER INSERT ON post_translations
WHEN NEW.published_version_id IS NOT NULL
BEGIN
  INSERT INTO post_search (post_translation_id, title, abstract, lead, body)
SELECT NEW.id, v.title, coalesce(v.abstract, ''), coalesce(v.lead, ''), v.body
FROM post_versions v WHERE v.id = NEW.published_version_id;

END;
CREATE TRIGGER post_search_after_update AFTER UPDATE OF published_version_id ON post_translations
BEGIN
  DELETE FROM post_search WHERE post_translation_id = OLD.id;
  INSERT INTO post_search (post_translation_id, title, abstract, lead, body)
SELECT NEW.id, v.title, coalesce(v.abstract, ''), coalesce(v.lead, ''), v.body
FROM post_versions v WHERE v.id = NEW.published_version_id;

END;
CREATE TRIGGER post_search_after_delete AFTER DELETE ON post_translations
BEGIN
  DELETE FROM post_search WHERE post_translation_id = OLD.id;
END;
CREATE TABLE `users`(
  `id` integer NOT NULL PRIMARY KEY AUTOINCREMENT,
  `display_name` varchar(255) NOT NULL,
  `email` varchar(255) NOT NULL UNIQUE,
  `password_hash` varchar(255) NOT NULL,
  `created_at` timestamp NOT NULL,
  `updated_at` timestamp NOT NULL
);
CREATE TABLE `sessions`(
  `id` integer NOT NULL PRIMARY KEY AUTOINCREMENT,
  `user_id` integer NOT NULL REFERENCES `users` ON DELETE CASCADE,
  `token_digest` varchar(255) NOT NULL UNIQUE,
  `csrf_token` varchar(255) NOT NULL,
  `created_at` timestamp NOT NULL,
  `last_seen_at` timestamp NOT NULL
);
CREATE INDEX `sessions_user_id_index` ON `sessions`(`user_id`);
CREATE TABLE `tag_redirects`(
  `slug` varchar(255) NOT NULL PRIMARY KEY,
  `tag_id` integer NOT NULL REFERENCES `tags` ON DELETE CASCADE
);
INSERT INTO schema_migrations (filename) VALUES
('20261210212708_create_languages.rb'),
('20261210212800_create_posts_and_slugs.rb'),
('20261210212900_create_post_translations_and_versions.rb'),
('20261210213000_create_tags.rb'),
('20261210230000_create_pages.rb'),
('20261211000000_create_settings.rb'),
('20261211000100_create_links.rb'),
('20261211010000_create_post_search.rb'),
('20261211020000_create_users_and_sessions.rb'),
('20261211030000_create_tag_redirects.rb'),
('20261211040000_add_post_images.rb'),
('20261211050000_add_default_to_languages.rb');
