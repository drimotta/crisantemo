# This seeds file should create the database records required to run the app.
#
# The code should be idempotent so that it can be executed at any time.
#
# To load the seeds, run `hanami db seed`. Seeds are also loaded as part of `hanami db prepare`.

# English is the default language and must always exist and be enabled
# (docs/user-stories/v0.1.0/02-site-settings.md, LANGUAGES).
languages = Hanami.app["relations.languages"]
if languages.by_pk("en").one
  languages.by_pk("en").update(enabled: true)
else
  languages.insert(code: "en", name: "English", enabled: true, position: 0)
end
