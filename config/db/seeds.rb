# This seeds file should create the database records required to run the app.
#
# The code should be idempotent so that it can be executed at any time.
#
# To load the seeds, run `hanami db seed`. Seeds are also loaded as part of `hanami db prepare`.

# The site needs a default language, enabled (it takes the URLs without a
# suffix; see the admin's languages page). A fresh site starts with
# English as the default; later runs keep whatever the admin chose.
languages = Hanami.app["relations.languages"]
languages.insert(code: "en", name: "English", enabled: true, position: 0) unless languages.by_pk("en").one
if languages.where(default: true).count.zero?
  languages.by_pk("en").update(default: true)
end
languages.where(default: true).update(enabled: true)
