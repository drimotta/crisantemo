# frozen_string_literal: true

module Crisantemo
  module Relations
    # ROM relation for the `post_translations` table; the schema is inferred from the
    # database (see config/db/migrate).
    class PostTranslations < Crisantemo::DB::Relation
      schema :post_translations, infer: true
    end
  end
end
