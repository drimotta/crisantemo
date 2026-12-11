# frozen_string_literal: true

module Crisantemo
  module Relations
    # ROM relation for the `page_translations` table; the schema is inferred
    # from the database (see config/db/migrate).
    class PageTranslations < Crisantemo::DB::Relation
      schema :page_translations, infer: true
    end
  end
end
