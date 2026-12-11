# Crisantemo

A minimalist, multilingual blogging platform built with Hanami 3, SQLite
and Tailwind CSS, with no JavaScript framework.

- Posts with translations, drafts, version history, scheduling and tags.
- Static pages, linkable from the sidebar and the footer.
- Language chosen by URL suffix (`/some-post/pt-br`); English is the
  default and the fallback.
- Full-text search, Atom feeds, sitemap, Open Graph tags.
- No comments, no analytics, no cookies on the public site.
- WCAG 2.2 AA, checked with axe-core in the test suite.
- Hardened admin area: argon2id passwords, server-side sessions, CSRF
  tokens, rate-limited sign-in, a strict Content-Security-Policy.

## Requirements

- Ruby 4.0 (see `.ruby-version`) and Bundler
- Node.js 22+ and npm (asset build: esbuild and Tailwind)
- SQLite 3 with FTS5 (included in most builds)
- Google Chrome, for the browser tests

## Setup

```sh
bundle install
npm ci
bundle exec hanami assets compile
bundle exec hanami db prepare          # development database
HANAMI_ENV=test bundle exec hanami db prepare
bundle exec rake users:create NAME="Your Name" EMAIL=you@example.com
```

`users:create` prompts for the password twice, without echo. Passwords
need at least 12 characters.

## Development

```sh
bin/dev                     # server on http://localhost:2300, assets rebuilt on change
bundle exec rake test       # the whole suite: unit, request and browser tests
```

The admin area is at `/admin`. To reset a password (there are no
reset emails), and end that user's sessions:

```sh
bundle exec rake users:reset_password EMAIL=you@example.com
```

## Deployment notes

- **HTTPS is required.** Outside development the session cookie is
  `Secure`, so signing in only works over HTTPS.
- **Mount path.** The app can be served at the root or under any path
  (for example `/blog`): set it in the HTTP server (Rack `SCRIPT_NAME`).
  Every link, redirect, asset, feed and sitemap URL follows it.
- **robots.txt.** Crawlers only read `/robots.txt` at the domain root.
  When the app is mounted under a path, have the HTTP server serve the
  app's `<mount>/robots.txt` at the root.
- **One process.** Sign-in and search rate limits are counted in memory,
  per process. With several processes each counts separately.
- **Time zone.** Set the site time zone in Settings: dates are shown in
  it, and scheduled posts go live by it. Month archives group posts by
  UTC month.
- **Backups.** All data is in the SQLite file named by `DATABASE_URL`.

## Architecture

| Area | Where |
| --- | --- |
| Routes (public and admin) | `config/routes.rb` |
| Language suffix, error pages, security headers (Rack middleware) | `lib/crisantemo/web/` |
| Public read queries | `app/repos/post_repo.rb`, `page_repo.rb`, `settings_repo.rb`, `link_repo.rb` |
| Writing content (validation and rules) | `app/content/*_editor.rb`, `slug_policy.rb`, `image_check.rb` |
| Markdown rendering and excerpts | `app/content/markdown.rb`, `excerpt.rb` |
| Users, passwords, sessions | `app/auth/` |
| Admin base action (session, CSRF, no-store) | `app/admin_action.rb` |
| Feeds and sitemap | `app/feeds/` |
| Tests | `test/` (Minitest; `test/features` drive headless Chrome) |

Specifications and user stories are kept outside this repository.
