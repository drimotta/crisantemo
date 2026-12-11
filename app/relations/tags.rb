# frozen_string_literal: true

module Crisantemo
  module Relations
    # ROM relation for the `tags` table; the schema is inferred from the
    # database (see config/db/migrate).
    class Tags < Crisantemo::DB::Relation
      schema :tags, infer: true
    end
  end
end
