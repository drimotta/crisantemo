CREATE TABLE `schema_migrations`(`filename` varchar(255) NOT NULL PRIMARY KEY);
CREATE TABLE `languages`(
  `code` varchar(255) NOT NULL PRIMARY KEY,
  `name` varchar(255) NOT NULL,
  `enabled` boolean DEFAULT(1) NOT NULL,
  `position` integer DEFAULT(0) NOT NULL
);
CREATE TABLE `posts`(
  `id` integer NOT NULL PRIMARY KEY AUTOINCREMENT,
  `published_at` timestamp NOT NULL,
  `deleted_at` timestamp,
  `created_at` timestamp NOT NULL,
  `updated_at` timestamp NOT NULL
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
  `published_at` timestamp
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
INSERT INTO schema_migrations (filename) VALUES
('20261210212708_create_languages.rb'),
('20261210212800_create_posts_and_slugs.rb'),
('20261210212900_create_post_translations_and_versions.rb'),
('20261210213000_create_tags.rb'),
('20261210230000_create_pages.rb'),
('20261211000000_create_settings.rb'),
('20261211000100_create_links.rb');
